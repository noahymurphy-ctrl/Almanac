import Foundation

/// Today's Study — a hand-curated shelf of design worth sixty seconds.
/// One pick per morning, rotating deterministically so the email and the
/// panel always agree. Add to the shelf freely; order is shuffle-stable.
enum DesignShelf {
    static func pick(for date: Date = Date()) -> DesignPick {
        let day = Int(date.timeIntervalSince1970 / 86400)
        return shelf[day % shelf.count]
    }

    static let shelf: [DesignPick] = [
        // — Studios & practices —
        .init(category: "Studio", title: "COLLINS", url: "https://www.wearecollins.com",
              blurb: "Brand transformation with actual conviction — watch how every case study opens."),
        .init(category: "Studio", title: "Pentagram", url: "https://www.pentagram.com",
              blurb: "The world's oldest design partnership; filter by a single partner and study their range."),
        .init(category: "Studio", title: "DIA Studio", url: "https://dia.tv",
              blurb: "Kinetic typography as a house style — letters that behave like film."),
        .init(category: "Studio", title: "Studio Dumbar", url: "https://studiodumbar.com",
              blurb: "Dutch motion-first identity work; their DEMO festival reels are a masterclass."),
        .init(category: "Studio", title: "Instrument", url: "https://www.instrument.com",
              blurb: "Digital brand work with unusually disciplined art direction."),
        .init(category: "Studio", title: "Buck", url: "https://buck.co",
              blurb: "Motion design at the top of the craft — study the easing, not just the drawings."),
        .init(category: "Studio", title: "Order", url: "https://order.design",
              blurb: "Identity systems built like typography: grids, logic, restraint."),
        .init(category: "Studio", title: "Actual Source", url: "https://actualsource.work",
              blurb: "Book-first design practice with a store full of odd, beautiful objects."),

        // — Type foundries —
        .init(category: "Type foundry", title: "Klim Type Foundry", url: "https://klim.co.nz",
              blurb: "Read any 'design information' essay — the deepest type writing on the web."),
        .init(category: "Type foundry", title: "Commercial Type", url: "https://commercialtype.com",
              blurb: "The faces behind the Guardian and countless mastheads; specimen PDFs worth saving."),
        .init(category: "Type foundry", title: "Grilli Type", url: "https://www.grillitype.com",
              blurb: "Swiss foundry whose in-use gallery doubles as a layout course."),
        .init(category: "Type foundry", title: "Dinamo", url: "https://abcdinamo.com",
              blurb: "Playful engineering-minded type; try the interactive specimen toys."),
        .init(category: "Type foundry", title: "OH no Type Co", url: "https://ohnotype.co",
              blurb: "Type with a sense of humor and a blog that teaches you to see letters."),
        .init(category: "Type foundry", title: "Pangram Pangram", url: "https://pangrampangram.com",
              blurb: "Where half the modern internet's display type comes from — browse the mood pages."),
        .init(category: "Type foundry", title: "Sharp Type", url: "https://sharptype.co",
              blurb: "Editorial-grade typefaces; their specimen art direction is the pick itself."),

        // — Archives & history —
        .init(category: "Archive", title: "Letterform Archive", url: "https://letterformarchive.org/online-archive/",
              blurb: "Thousands of scanned specimens, posters, and manuals — the Bass and Lubalin holdings alone."),
        .init(category: "Archive", title: "Standards Manual", url: "https://standardsmanual.com",
              blurb: "The NASA and NYC Transit graphic standards, rescued and reissued — browse the spreads."),
        .init(category: "Archive", title: "Cooper Hewitt Collection", url: "https://collection.cooperhewitt.org",
              blurb: "The Smithsonian's design collection, searchable by color of all things."),
        .init(category: "Archive", title: "Eames Office", url: "https://www.eamesoffice.com",
              blurb: "'The details are not the details. They make the design.' See why."),
        .init(category: "Archive", title: "swissposters", url: "https://www.swissposters.ch",
              blurb: "A century of Swiss poster art — the grid before your grid."),
        .init(category: "Archive", title: "Fonts In Use", url: "https://fontsinuse.com",
              blurb: "An indexed archive of real-world typography; search any font you've ever wondered about."),
        .init(category: "Archive", title: "Are.na", url: "https://www.are.na",
              blurb: "Where designers keep their reference; wander any channel and follow the thread."),
        .init(category: "Archive", title: "Public Work", url: "https://public.work",
              blurb: "100,000 public-domain images in a search interface that's itself beautifully made."),

        // — Digital craft —
        .init(category: "Digital craft", title: "Bruno Simon", url: "https://bruno-simon.com",
              blurb: "The portfolio you drive a toy car through — still the benchmark for playful WebGL."),
        .init(category: "Digital craft", title: "Rauno Freiberg", url: "https://rauno.me",
              blurb: "Interface craft essays; 'Invisible Details of Interaction Design' will change how you click."),
        .init(category: "Digital craft", title: "Linear — how we design", url: "https://linear.app/method",
              blurb: "The quality bar for modern product design, and the thinking behind it."),
        .init(category: "Digital craft", title: "Emil Kowalski", url: "https://emilkowal.ski",
              blurb: "Animation on the web, taught by someone who sweats every millisecond of easing."),
        .init(category: "Digital craft", title: "Josh Comeau", url: "https://www.joshwcomeau.com",
              blurb: "Interactive articles where the page itself demonstrates the lesson."),
        .init(category: "Digital craft", title: "Family Values", url: "https://benji.org/family-values",
              blurb: "A short essay on software craft that reads like a manifesto for taste."),
        .init(category: "Digital craft", title: "Berkeley Graphics", url: "https://berkeleygraphics.com",
              blurb: "Engineering-grade design philosophy — the Berkeley Mono story is a founding document."),

        // — Inspiration feeds —
        .init(category: "Gallery", title: "SiteInspire", url: "https://www.siteinspire.com",
              blurb: "The most disciplined web design gallery going — filter by 'editorial' and study structure."),
        .init(category: "Gallery", title: "Godly", url: "https://godly.website",
              blurb: "Astronomically good web design, one screenshot at a time."),
        .init(category: "Gallery", title: "Minimal Gallery", url: "https://minimal.gallery",
              blurb: "Only the quiet sites make it in; notice how much whitespace carries."),
        .init(category: "Gallery", title: "Typewolf", url: "https://www.typewolf.com",
              blurb: "What fonts are actually working on the web right now, with honest commentary."),
        .init(category: "Gallery", title: "Dark Mode Design", url: "https://www.darkmodedesign.com",
              blurb: "A whole gallery of sites that commit to the dark — good reference for BeamBoard."),
        .init(category: "Gallery", title: "Footer Design", url: "https://www.footer.design",
              blurb: "An entire gallery devoted to footers — proof that no detail is beneath attention."),
        .init(category: "Gallery", title: "Curated Design", url: "https://www.curated.design",
              blurb: "A working library of web design organized by style, layout, and industry."),
        .init(category: "Gallery", title: "Mobbin", url: "https://mobbin.com",
              blurb: "Tens of thousands of real app screens, organized by flow — how the best apps actually do it."),

        // — People & essays —
        .init(category: "Essay", title: "Frank Chimero — The Shape of Design", url: "https://shapeofdesignbook.com",
              blurb: "A short free book on why we make things; chapter one is ten minutes well spent."),
        .init(category: "Essay", title: "Butterick's Practical Typography", url: "https://practicaltypography.com",
              blurb: "The whole craft of typography in one readable web book — start with 'summary of key rules'."),
        .init(category: "Essay", title: "Dieter Rams' ten principles", url: "https://www.vitsoe.com/us/about/good-design",
              blurb: "Less, but better — the ten commandments, from the source at Vitsœ."),
        .init(category: "Essay", title: "Tobias van Schneider", url: "https://vanschneider.com/blog",
              blurb: "Straight talk on taste, portfolios, and doing the work."),
        .init(category: "Essay", title: "Readymag Stories", url: "https://readymag.com/stories",
              blurb: "Design magazine where every issue is its own art-directed experience."),
        .init(category: "Essay", title: "The Brand Identity", url: "https://the-brandidentity.com",
              blurb: "Daily graphic design coverage with actual project depth, not just pretty grids."),
        .init(category: "Essay", title: "It's Nice That", url: "https://www.itsnicethat.com",
              blurb: "The broadest daily creative feed — skim the graphic design tag over coffee."),

        // — Craft adjacent —
        .init(category: "Craft", title: "Apple Human Interface Guidelines", url: "https://developer.apple.com/design/human-interface-guidelines",
              blurb: "You build Mac apps now — the HIG is the house style guide, and it reads well."),
        .init(category: "Craft", title: "Refactoring UI", url: "https://www.refactoringui.com",
              blurb: "Tactical, unpretentious UI advice — the free chapter alone fixes most layouts."),
        .init(category: "Craft", title: "Laws of UX", url: "https://lawsofux.com",
              blurb: "Psychology of interfaces as a deck of beautifully set cards."),
        .init(category: "Craft", title: "Checkboxland", url: "https://www.bryanbraun.com/checkboxland/",
              blurb: "Everything rendered in HTML checkboxes — constraint as a creative engine."),
        .init(category: "Craft", title: "The Pudding", url: "https://pudding.cool",
              blurb: "Visual essays where data design carries the story — scroll one start to finish."),
        .init(category: "Craft", title: "Poolsuite FM", url: "https://poolsuite.net",
              blurb: "A music player art-directed within an inch of its life — commitment to a bit, rewarded."),
    ]
}
