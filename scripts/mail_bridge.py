#!/usr/bin/env python3
"""Almanac mail bridge — Gmail IMAP scan + SMTP send, stdlib only.

Reads one JSON request on stdin, writes one JSON response on stdout.
Credentials are a Gmail address + app password (https://myaccount.google.com/apppasswords).

  {"mode":"scan","email":...,"password":...,"max":5}
  {"mode":"send","email":...,"password":...,"to":...,"subject":...,"html":...,"text":...}
"""

import imaplib
import json
import re
import smtplib
import sys
from datetime import datetime, timezone
from email.header import decode_header
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.parser import BytesHeaderParser
from email.utils import parseaddr, parsedate_to_datetime


def decode(value):
    if not value:
        return ""
    parts = decode_header(value)
    out = []
    for text, charset in parts:
        if isinstance(text, bytes):
            out.append(text.decode(charset or "utf-8", errors="replace"))
        else:
            out.append(text)
    return "".join(out).strip()


def scan(req):
    conn = imaplib.IMAP4_SSL("imap.gmail.com")
    conn.login(req["email"], req["password"])
    conn.select("INBOX", readonly=True)
    # Gmail's own filtering does the heavy lifting: primary tab, unread, recent.
    status, data = conn.search(None, "X-GM-RAW",
                               '"category:primary is:unread newer_than:2d"')
    ids = data[0].split() if status == "OK" else []
    messages = []
    parser = BytesHeaderParser()
    for msg_id in reversed(ids):  # newest first
        if len(messages) >= req.get("max", 5):
            break
        status, fetched = conn.fetch(
            msg_id, "(BODY.PEEK[HEADER.FIELDS (FROM SUBJECT DATE LIST-UNSUBSCRIBE)])")
        if status != "OK" or not fetched or not isinstance(fetched[0], tuple):
            continue
        headers = parser.parsebytes(fetched[0][1])
        if headers.get("List-Unsubscribe"):
            continue  # newsletters and promos aren't "needs a reply"
        name, addr = parseaddr(decode(headers.get("From")))
        if re.search(r"no-?reply|donotreply|notifications?@|mailer-daemon", addr, re.I):
            continue
        if addr.lower() == req["email"].lower():
            continue  # Almanac's own editions must not scan themselves
        age_hours = 0
        try:
            sent = parsedate_to_datetime(headers.get("Date"))
            if sent.tzinfo is None:
                sent = sent.replace(tzinfo=timezone.utc)
            age_hours = max(0, int((datetime.now(timezone.utc) - sent).total_seconds() // 3600))
        except Exception:
            pass
        messages.append({
            "from_name": name or addr.split("@")[0],
            "from_email": addr,
            "subject": decode(headers.get("Subject")) or "(no subject)",
            "age_hours": age_hours,
        })
    conn.logout()
    return {"ok": True, "messages": messages}


def send(req):
    msg = MIMEMultipart("alternative")
    msg["Subject"] = req["subject"]
    msg["From"] = f"Almanac <{req['email']}>"
    msg["To"] = req["to"]
    msg.attach(MIMEText(req.get("text", ""), "plain", "utf-8"))
    msg.attach(MIMEText(req["html"], "html", "utf-8"))
    with smtplib.SMTP_SSL("smtp.gmail.com", 465, timeout=30) as smtp:
        smtp.login(req["email"], req["password"])
        smtp.sendmail(req["email"], [req["to"]], msg.as_string())
    return {"ok": True}


def main():
    try:
        req = json.load(sys.stdin)
        if req["mode"] == "scan":
            result = scan(req)
        elif req["mode"] == "send":
            result = send(req)
        else:
            result = {"ok": False, "error": f"unknown mode {req['mode']!r}"}
    except imaplib.IMAP4.error as e:
        result = {"ok": False, "error": f"Gmail sign-in failed: {e}"}
    except smtplib.SMTPAuthenticationError:
        result = {"ok": False, "error": "Gmail sign-in failed — check the app password"}
    except Exception as e:  # report, never crash the app
        result = {"ok": False, "error": str(e)}
    json.dump(result, sys.stdout)


if __name__ == "__main__":
    main()
