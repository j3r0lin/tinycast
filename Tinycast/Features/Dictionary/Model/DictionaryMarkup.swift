import Foundation

/// Reads a Dictionary Services XHTML record, whose span classes are its only structure.
enum DictionaryMarkup {
    static func blocks(fromXHTML xhtml: String) -> [DictionaryEntry.Block] {
        if xhtml.contains("<oaldpe") {
            return OALDPEReader.blocks(fromXHTML: xhtml)
        }
        let reader = Reader()
        let parser = XMLParser(data: Data(xhtml.utf8))
        parser.delegate = reader
        guard parser.parse() else { return [] }
        return reader.blocks
    }
}

private final class Reader: NSObject, XMLParserDelegate {
    private typealias Run = DictionaryEntry.Run
    private typealias Style = DictionaryEntry.Style

    private enum Kind {
        case partOfSpeech, sense(number: String?), subsense, note, phrase, example, paragraph
    }

    /// What an element started, so its end knows what to close.
    private enum Role {
        case none, ignored, headGroup, title, headword, syllables, homograph, pronunciation
        case senseNumber, sectionLabel, block, container
    }

    private struct Frame {
        let role: Role
        let style: Style?
        let isDefinition: Bool
    }

    /// Elements that end an auto-opened paragraph: the etymology, a sub-entry, a sense group.
    private static let containers: Set<String> = [
        "entry", "sg", "se1", "se2", "etym", "subEntry", "subEntryBlock",
        "semb", "idmsec", "pvsec", "csec", "drvsec", "x_xo1"
    ]

    private static let blocks: Set<String> = [
        "posg", "gramb", "msDict", "msThes", "note", "box", "cn", "exg", "x_xoh", "idm", "pvg", "cwg", "drvg"
    ]

    private static let sectionLabels: Set<String> = ["tg_idmb", "tg_pvb", "tg_cb"]

    /// Spans the stylesheet sets apart by margin alone, so their text abuts its neighbour's.
    private static let spacedBefore: Set<String> = [
        "trg", "ind", "frmg", "ps", "u", "xrg", "xrlabelGroup"
    ]

    private static let unspacedBefore: Set<Character> = [
        ",", ".", ";", ":", "!", "?", ")", "]", "、", "，", "。", "；", "：", "！", "？", "）", "】", "〕"
    ]

    /// The `| … |` or `/ … /` a pronunciation is printed between.
    private static let pronunciationFrame = CharacterSet.whitespaces.union(["|", "/"])

    private static let styles: [String: Style] = [
        "eg": .example, "ex": .example,
        "gg": .label, "lg": .label, "reg": .label, "ge": .label, "sy": .label, "pos": .label,
        "ps": .label, "ind": .label, "co": .label, "lev": .label, "fld": .label, "gr": .label,
        "cnt": .label, "usage": .label, "oup_label": .label, "ty_pinyin": .label,
        "inf": .strong, "f": .strong, "v": .strong, "l": .strong, "bold": .strong, "frm": .strong,
        "idm": .strong, "pv": .strong, "cw": .strong, "drv": .strong,
        "ff": .italic, "tx": .italic, "italic": .italic
    ]

    private(set) var blocks: [DictionaryEntry.Block] = []
    private var stack: [Frame] = []
    private var open: (kind: Kind, runs: [Run], depth: Int)?

    private var headwordPending = false
    private var headword = ""
    private var syllables = ""
    private var homograph = ""
    private var pronunciation: String?
    private var sectionLabel = ""
    private var senseNumber: String?
    private var wordBreakDue = false
    private var definitionJustEnded = false

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
        qualifiedName: String?, attributes: [String: String] = [:]
    ) {
        let classes = Set((attributes["class"] ?? "").split(separator: " ").map(String.init))
        let followsDefinition = definitionJustEnded
        definitionJustEnded = false
        var role = role(for: classes, element: name)
        // A colon runs examples on from their definition; without one they start their own line.
        if role == .none, classes.contains("eg"), followsDefinition, !openEndsWithColon {
            role = .block
        }
        let style = classes.lazy.compactMap { Self.styles[$0] }.first
        if !classes.isDisjoint(with: Self.spacedBefore) { wordBreakDue = true }
        switch role {
        case .headGroup, .title:
            headwordPending = true
            headword = ""
            syllables = ""
            homograph = ""
            pronunciation = nil
        case .senseNumber:
            close()
            // A sense nested before any text of its parent's shares its line: `1 a`.
            senseNumber = senseNumber.map { $0 + " " } ?? ""
        case .sectionLabel:
            close()
            sectionLabel = ""
        case .block:
            openBlock(kind(for: classes))
        case .container:
            if case .partOfSpeech = open?.kind { close() }
        default:
            break
        }
        stack.append(Frame(role: role, style: style, isDefinition: classes.contains("df")))
    }

    func parser(
        _ parser: XMLParser, didEndElement name: String, namespaceURI: String?,
        qualifiedName: String?
    ) {
        guard let frame = stack.popLast() else { return }
        definitionJustEnded = frame.isDefinition
        switch frame.role {
        case .headGroup, .title:
            emitHeadword()
            close()
        case .senseNumber:
            senseNumber = senseNumber?.collapsingWhitespace.nilIfEmpty
        case .sectionLabel:
            blocks.append(.section(sectionLabel.collapsingWhitespace))
        case .block:
            close()
        case .container:
            if let open, open.depth >= stack.count { close() }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        switch stack.last(where: { $0.role != .none })?.role {
        case .headword, .title: headword += string
        case .syllables: syllables += string
        case .homograph: homograph += string
        case .pronunciation: pronunciation = (pronunciation ?? "") + string
        case .senseNumber: senseNumber? += string.filter { $0.isNumber || $0.isLetter || $0 == " " }
        case .sectionLabel: sectionLabel += string
        case .ignored: break
        case .headGroup:
            // A usage note or cross-reference in the head group follows the headword it qualifies.
            if !string.allSatisfy(\.isWhitespace) { emitHeadword() }
            append(string)
        default: append(string)
        }
    }

    func parserDidEndDocument(_ parser: XMLParser) {
        close()
    }

    /// A record built from the plain Dictionary Development Kit template has no classes at all.
    private func role(for classes: Set<String>, element: String) -> Role {
        if stack.contains(where: { $0.role == .headGroup }) {
            if classes.contains("ty_hom") { return .homograph }
            if !classes.isDisjoint(with: ["hw", "hvg"]) { return .headword }
            if classes.contains("syl_txt") { return .syllables }
            if !classes.isDisjoint(with: ["prx", "pr"]) { return .pronunciation }
            return .none
        }
        if !classes.isDisjoint(with: ["hg", "hwg"]) { return .headGroup }
        if element == "h1" { return .title }
        if classes.contains("x_xoLblBlk") { return .sectionLabel }
        if classes.contains("ty_label"), !classes.isDisjoint(with: Self.sectionLabels) {
            return .sectionLabel
        }
        // A sense's `sn` is its number; a sub-sense's or example's is the bullet its block implies.
        if classes.contains("sn") {
            return classes.contains("tg_msDict") || isInExample ? .ignored : .senseNumber
        }
        if classes.contains("ty_label"), !classes.isDisjoint(with: ["tg_semb", "tg_se2"]) {
            return .senseNumber
        }
        if classes.contains("tg_se1") { return .ignored }
        if !classes.isDisjoint(with: Self.blocks) { return .block }
        if !classes.isDisjoint(with: Self.containers) || element == "p" { return .container }
        return .none
    }

    private func kind(for classes: Set<String>) -> Kind {
        if !classes.isDisjoint(with: ["posg", "gramb"]) { return .partOfSpeech }
        if !classes.isDisjoint(with: ["note", "box", "cn"]) { return .note }
        if !classes.isDisjoint(with: ["x_xoh", "idm", "pvg", "cwg", "drvg"]) { return .phrase }
        if classes.contains("t_subsense") { return .subsense }
        if classes.contains("eg") { return .example }
        if classes.contains("exg") { return pendingSense(or: .example) }
        defer { senseNumber = nil }
        return .sense(number: senseNumber)
    }

    private var openEndsWithColon: Bool {
        open?.runs.last?.text.trimmingCharacters(in: .whitespaces).hasSuffix(":") ?? false
    }

    private var isInExample: Bool {
        if case .example = open?.kind { return true }
        return false
    }

    private func pendingSense(or fallback: Kind) -> Kind {
        guard let number = senseNumber else { return fallback }
        senseNumber = nil
        return .sense(number: number)
    }

    private func emitHeadword() {
        guard headwordPending else { return }
        headwordPending = false
        close()
        let word = syllables.isEmpty ? headword : syllables
        blocks.append(
            .headword(
                word.collapsingWhitespace, homograph: homograph.collapsingWhitespace.nilIfEmpty,
                pronunciation: pronunciation?.trimmingCharacters(in: Self.pronunciationFrame)
                    .collapsingWhitespace.nilIfEmpty))
    }

    private func openBlock(_ kind: Kind) {
        close()
        open = (kind, [], stack.count)
    }

    private func append(_ text: String) {
        var string = text
        if wordBreakDue, let first = string.first(where: { !$0.isWhitespace }) {
            wordBreakDue = false
            if !Self.unspacedBefore.contains(first) { string = " " + string }
        }
        if open == nil {
            guard !string.allSatisfy(\.isWhitespace) else { return }
            // Loose text belongs to the nearest container, so it closes when that does.
            let depth = stack.lastIndex { $0.role == .container } ?? 0
            open = (pendingSense(or: .paragraph), [], depth)
        }
        let style = stack.last { $0.style != nil }?.style ?? .plain
        guard var block = open else { return }
        if let last = block.runs.indices.last, block.runs[last].style == style {
            block.runs[last].text += string
        } else {
            block.runs.append(Run(text: string, style: style))
        }
        open = block
    }

    private func close() {
        guard let block = open else { return }
        open = nil
        let runs = block.runs.trimmed
        guard !runs.isEmpty else { return }
        switch block.kind {
        case .partOfSpeech: blocks.append(.partOfSpeech(runs))
        case .sense(let number): blocks.append(.sense(number: number, runs))
        case .subsense: blocks.append(.subsense(runs))
        case .note: blocks.append(.note(runs))
        case .phrase: blocks.append(.phrase(runs))
        case .example: blocks.append(.example(runs))
        case .paragraph: blocks.append(.paragraph(runs))
        }
    }
}

extension [DictionaryEntry.Run] {
    /// Whitespace collapsed across run boundaries, and none left at either end.
    fileprivate var trimmed: [DictionaryEntry.Run] {
        var result: [DictionaryEntry.Run] = []
        var endsInSpace = true
        for run in self {
            var text = ""
            for character in run.text {
                // A separator that trailed the previous block's text never leads this one.
                if result.isEmpty, text.isEmpty, character == "," || character == ";" { continue }
                if character.isWhitespace {
                    if !endsInSpace { text.append(" ") }
                    endsInSpace = true
                } else {
                    text.append(character)
                    endsInSpace = false
                }
            }
            if !text.isEmpty { result.append(DictionaryEntry.Run(text: text, style: run.style)) }
        }
        if endsInSpace, let last = result.indices.last {
            result[last].text.removeLast()
            if result[last].text.isEmpty { result.removeLast() }
        }
        return result
    }
}

extension String {
    fileprivate var collapsingWhitespace: String {
        split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    fileprivate var nilIfEmpty: String? { isEmpty ? nil : self }
}

/// Reads the Oxford Advanced Learner's Dictionary (OALDPE) record, which wraps the entry in
/// `<oaldpe>` and marks structure with its own classes rather than Apple's.
private final class OALDPEReader {
    typealias Block = DictionaryEntry.Block
    typealias Run = DictionaryEntry.Run
    typealias Style = DictionaryEntry.Style

    private static let unspacedBefore: Set<Character> = [
        ",", ".", ";", ":", "!", "?", ")", "]", "、", "，", "。", "；", "：", "！", "？", "）", "】", "〕"
    ]

    static func blocks(fromXHTML xhtml: String) -> [DictionaryEntry.Block] {
        let builder = MarkupTreeBuilder()
        let parser = XMLParser(data: Data(xhtml.utf8))
        parser.delegate = builder
        guard parser.parse() else { return [] }
        let reader = OALDPEReader()
        var entryBlocks: [Block] = []
        for node in builder.root.descendants(withClass: "entry") {
            entryBlocks += reader.blocks(for: node)
        }
        return entryBlocks
    }

    private func blocks(for entry: MarkupNode) -> [Block] {
        var result: [Block] = []
        guard let top = entry.firstChild(withClass: "top-container"),
            let webtop = top.firstDescendant(withClass: "webtop")
        else { return [] }

        if let heading = webtop.children.first(where: { !$0.isText && $0.name == "h1" }) {
            let word = text(of: heading).collapsingWhitespace
            let pronunciation = pronunciation(in: webtop.firstDescendant(withClass: "phonetics"))
            result.append(.headword(word, homograph: nil, pronunciation: pronunciation))
        }

        var posRuns: [Run] = []
        for child in webtop.children where !child.isText {
            if child.name == "h1" || child.hasClass("phonetics") || child.hasClass("symbols")
                || child.hasClass("collapse") || child.hasClass("jumplinks") || child.hasClass("jumplink")
            { continue }
            if child.hasClass("pos") || child.hasClass("grammar") {
                collect(
                    child, style: .label, chineseStyle: .label, inlineStyles: false,
                    separateFirst: !posRuns.isEmpty, to: &posRuns)
            } else if child.hasClass("variants") {
                collect(
                    child, style: .plain, chineseStyle: .label, inlineStyles: true,
                    separateFirst: !posRuns.isEmpty, to: &posRuns)
            } else if child.hasClass("labels") || child.hasClass("use") {
                collect(
                    child, style: .label, chineseStyle: .label, inlineStyles: false,
                    separateFirst: !posRuns.isEmpty, to: &posRuns)
            }
        }
        let trimmedPos = posRuns.trimmed
        if !trimmedPos.isEmpty { result.append(.partOfSpeech(trimmedPos)) }

        for child in entry.children where !child.isText {
            if child.hasClass("top-container") { continue }
            if child.name == "ol" {
                result += senseBlocks(in: child)
            } else if child.hasClass("idioms") {
                result += idiomBlocks(in: child)
            } else if child.hasClass("collapse"), let origin = wordOriginBlocks(in: child) {
                result += origin
            }
        }
        return result
    }

    // MARK: - Head

    private func pronunciation(in phonetics: MarkupNode?) -> String? {
        guard let phonetics else { return nil }
        struct Spoken {
            let region: String?
            let value: String
        }
        var spoken: [Spoken] = []
        for child in phonetics.children where !child.isText {
            let region: String?
            if child.hasClass("phons_br") {
                region = "BrE"
            } else if child.hasClass("phons_n_am") {
                region = "AmE"
            } else {
                continue
            }
            for phon in child.descendants(withClass: "phon") {
                let value = text(of: phon).collapsingWhitespace
                if !value.isEmpty { spoken.append(Spoken(region: region, value: value)) }
            }
        }
        if spoken.isEmpty {
            for phon in phonetics.descendants(withClass: "phon") {
                let value = text(of: phon).collapsingWhitespace
                if !value.isEmpty { spoken.append(Spoken(region: nil, value: value)) }
            }
        }
        guard !spoken.isEmpty else { return nil }
        if spoken.count == 1 || Set(spoken.map(\.value)).count == 1 { return spoken[0].value }
        return spoken.map { ($0.region.map { $0 + " " } ?? "") + $0.value }.joined(separator: ", ")
    }

    // MARK: - Senses

    private func senseBlocks(in list: MarkupNode) -> [Block] {
        var result: [Block] = []
        for child in list.children where !child.isText {
            if child.hasClass("shcut-g") {
                for item in child.children where !item.isText {
                    if item.name == "h2" && item.hasClass("shcut") {
                        let title = collectedText(item, style: .plain, chineseStyle: .plain, inlineStyles: false)
                        if !title.isEmpty { result.append(.section(title)) }
                    } else if item.hasClass("sense") {
                        result += blocks(forSense: item)
                    } else if item.hasClass("collapse"), let origin = wordOriginBlocks(in: item) {
                        result += origin
                    }
                }
            } else if child.hasClass("sense") {
                result += blocks(forSense: child)
            } else if child.name == "h2" && child.hasClass("shcut") {
                let title = collectedText(child, style: .plain, chineseStyle: .plain, inlineStyles: false)
                if !title.isEmpty { result.append(.section(title)) }
            } else if child.hasClass("collapse"), let origin = wordOriginBlocks(in: child) {
                result += origin
            }
        }
        return result
    }

    private func blocks(forSense sense: MarkupNode) -> [Block] {
        var number: String?
        var runs: [Run] = []
        var trailing: [Block] = []
        for child in sense.children where !child.isText {
            if child.hasClass("iteration") {
                let value = text(of: child).collapsingWhitespace
                // A single-sense entry shows a placeholder box instead of a number.
                if value.contains(where: \.isNumber) { number = value }
            } else {
                handleSenseChild(child, runs: &runs, trailing: &trailing)
            }
        }
        var result: [Block] = []
        let trimmed = runs.trimmed
        if !trimmed.isEmpty { result.append(.sense(number: number, trimmed)) }
        result += trailing
        return result
    }

    private func handleSenseChild(_ child: MarkupNode, runs: inout [Run], trailing: inout [Block]) {
        if child.hasClass("sensetop") {
            for item in child.children where !item.isText {
                handleSenseChild(item, runs: &runs, trailing: &trailing)
            }
        } else if child.hasClass("def") {
            collect(
                child, style: .plain, chineseStyle: .plain, inlineStyles: true,
                separateFirst: !runs.isEmpty, to: &runs)
        } else if child.name == "deft" {
            append(text(of: child), style: .plain, separate: true, to: &runs)
        } else if child.hasClass("grammar") || child.hasClass("cf") || child.hasClass("labels")
            || child.hasClass("use") || child.hasClass("dis-g")
        {
            collect(
                child, style: .label, chineseStyle: .label, inlineStyles: false,
                separateFirst: !runs.isEmpty, to: &runs)
        } else if child.hasClass("variants") {
            collect(
                child, style: .plain, chineseStyle: .label, inlineStyles: true,
                separateFirst: !runs.isEmpty, to: &runs)
        } else if child.hasClass("examples") {
            trailing += exampleBlocks(in: child)
        } else if child.hasClass("un") {
            var note: [Run] = []
            collect(child, style: .plain, chineseStyle: .plain, inlineStyles: true, to: &note)
            let trimmed = note.trimmed
            if !trimmed.isEmpty { trailing.append(.note(trimmed)) }
        } else if child.hasClass("xrefs") {
            var xref: [Run] = []
            collect(child, style: .label, chineseStyle: .label, inlineStyles: true, to: &xref)
            let trimmed = xref.trimmed
            if !trimmed.isEmpty { trailing.append(.phrase(trimmed)) }
        } else if child.hasClass("collapse"), let origin = wordOriginBlocks(in: child) {
            trailing += origin
        }
    }

    // MARK: - Examples

    private func exampleBlocks(in list: MarkupNode) -> [Block] {
        var result: [Block] = []
        for item in list.children where !item.isText && item.name == "li" {
            var runs: [Run] = []
            for child in item.children where !child.isText && !isSkipped(child) {
                if child.hasClass("x") || child.hasClass("unx") {
                    collect(
                        child, style: .example, chineseStyle: .plain, inlineStyles: false,
                        separateFirst: !runs.isEmpty, to: &runs)
                } else if child.name == "undt" {
                    append(text(of: child), style: .plain, separate: true, to: &runs)
                } else if child.hasClass("cf") || child.hasClass("labels") || child.hasClass("un") {
                    collect(
                        child, style: .label, chineseStyle: .label, inlineStyles: false,
                        separateFirst: !runs.isEmpty, to: &runs)
                }
            }
            let trimmed = runs.trimmed
            if !trimmed.isEmpty { result.append(.example(trimmed)) }
        }
        return result
    }

    // MARK: - Word Origin, Idioms

    private func wordOriginBlocks(in collapse: MarkupNode) -> [Block]? {
        guard let unbox = collapse.firstDescendant(withClass: "unbox"),
            unbox.attributes["unbox"] == "wordorigin"
        else { return nil }
        var result: [Block] = []
        if let title = unbox.firstDescendant(withClass: "box_title") {
            let heading = collectedText(title, style: .plain, chineseStyle: .plain, inlineStyles: false)
            if !heading.isEmpty { result.append(.section(heading)) }
        }
        if let body = unbox.firstDescendant(withClass: "body") {
            let paragraphs = body.children.filter { !$0.isText && $0.hasClass("p") }
            for paragraph in paragraphs.isEmpty ? [body] : paragraphs {
                var runs: [Run] = []
                collect(paragraph, style: .plain, chineseStyle: .plain, inlineStyles: true, to: &runs)
                let trimmed = runs.trimmed
                if !trimmed.isEmpty { result.append(.paragraph(trimmed)) }
            }
        }
        return result.isEmpty ? nil : result
    }

    private func idiomBlocks(in idioms: MarkupNode) -> [Block] {
        var result: [Block] = []
        for child in idioms.children where !child.isText {
            if child.hasClass("idioms_heading") {
                let heading = collectedText(child, style: .plain, chineseStyle: .plain, inlineStyles: false)
                if !heading.isEmpty { result.append(.section(heading)) }
            } else if child.hasClass("idm-g") {
                if let webtop = child.firstDescendant(withClass: "webtop") {
                    var runs: [Run] = []
                    for item in webtop.children where !item.isText {
                        if item.hasClass("idm") {
                            append(text(of: item), style: .strong, to: &runs)
                        } else if item.hasClass("labels") {
                            collect(
                                item, style: .label, chineseStyle: .label, inlineStyles: false,
                                separateFirst: !runs.isEmpty, to: &runs)
                        } else if item.hasClass("variants") {
                            collect(
                                item, style: .plain, chineseStyle: .label, inlineStyles: true,
                                separateFirst: !runs.isEmpty, to: &runs)
                        }
                    }
                    let trimmed = runs.trimmed
                    if !trimmed.isEmpty { result.append(.phrase(trimmed)) }
                }
                if let list = child.firstChild(named: "ol") {
                    result += senseBlocks(in: list)
                }
            } else if child.hasClass("un") {
                var note: [Run] = []
                collect(child, style: .plain, chineseStyle: .plain, inlineStyles: true, to: &note)
                let trimmed = note.trimmed
                if !trimmed.isEmpty { result.append(.note(trimmed)) }
            }
        }
        return result
    }

    // MARK: - Text

    private func isSkipped(_ node: MarkupNode) -> Bool {
        node.name == "script" || node.name == "style" || node.hasClass("sound")
            || node.hasClass("symbols")
    }

    private func text(of node: MarkupNode) -> String {
        if node.isText { return node.text }
        var result = ""
        for child in node.children {
            if child.isText {
                result += child.text
            } else if !isSkipped(child) {
                result += text(of: child)
            }
        }
        return result
    }

    private func inlineStyle(for node: MarkupNode) -> Style? {
        if node.hasClass("eb") || node.hasClass("cl") || node.hasClass("v") || node.hasClass("xh") {
            return .strong
        }
        if node.hasClass("ei") || node.hasClass("ff") { return .italic }
        return nil
    }

    private func collectedText(
        _ node: MarkupNode, style: Style, chineseStyle: Style, inlineStyles: Bool
    ) -> String {
        var runs: [Run] = []
        collect(node, style: style, chineseStyle: chineseStyle, inlineStyles: inlineStyles, to: &runs)
        return runs.trimmed.text.collapsingWhitespace
    }

    private func collect(
        _ node: MarkupNode, style: Style, chineseStyle: Style? = nil, inlineStyles: Bool = true,
        separateFirst: Bool = false, to runs: inout [Run]
    ) {
        var separate = separateFirst
        for child in node.children {
            if child.isText {
                append(child.text, style: style, separate: separate, to: &runs)
                separate = false
            } else if isSkipped(child) {
                continue
            } else if child.name == "chn" {
                append(text(of: child), style: chineseStyle ?? style, separate: true, to: &runs)
                separate = false
            } else {
                let childStyle = (inlineStyles ? inlineStyle(for: child) : nil) ?? style
                collect(
                    child, style: childStyle, chineseStyle: chineseStyle, inlineStyles: inlineStyles,
                    separateFirst: separate, to: &runs)
                separate = false
            }
        }
    }

    private func append(_ text: String, style: Style, separate: Bool = false, to runs: inout [Run]) {
        var string = text
        if string.allSatisfy(\.isWhitespace) {
            guard let last = runs.indices.last else { return }
            if let character = runs[last].text.last, !character.isWhitespace {
                runs[last].text.append(" ")
            }
            return
        }
        if separate, let last = runs.indices.last, let character = runs[last].text.last,
            !character.isWhitespace
        {
            if let first = string.first(where: { !$0.isWhitespace }),
                !OALDPEReader.unspacedBefore.contains(first)
            {
                string = " " + string
            }
        }
        if let last = runs.indices.last, runs[last].style == style {
            runs[last].text += string
        } else {
            runs.append(Run(text: string, style: style))
        }
    }
}

/// A minimal DOM so the OALDPE reader can walk children in document order.
private final class MarkupNode {
    let name: String
    let attributes: [String: String]
    let isText: Bool
    var text: String
    var children: [MarkupNode] = []

    init(name: String, attributes: [String: String] = [:], text: String = "") {
        self.name = name
        self.attributes = attributes
        self.isText = false
        self.text = text
    }

    init(text: String) {
        self.name = "#text"
        self.attributes = [:]
        self.isText = true
        self.text = text
    }

    func hasClass(_ name: String) -> Bool {
        attributes["class"]?.split(separator: " ").contains(Substring(name)) ?? false
    }

    func firstChild(named name: String) -> MarkupNode? {
        children.first { !$0.isText && $0.name == name }
    }

    func firstChild(withClass name: String) -> MarkupNode? {
        children.first { !$0.isText && $0.hasClass(name) }
    }

    func firstDescendant(withClass name: String) -> MarkupNode? {
        for child in children where !child.isText {
            if child.hasClass(name) { return child }
            if let found = child.firstDescendant(withClass: name) { return found }
        }
        return nil
    }

    func descendants(withClass name: String) -> [MarkupNode] {
        var result: [MarkupNode] = []
        for child in children where !child.isText {
            if child.hasClass(name) { result.append(child) }
            result += child.descendants(withClass: name)
        }
        return result
    }
}

private final class MarkupTreeBuilder: NSObject, XMLParserDelegate {
    let root = MarkupNode(name: "#document")
    private var stack: [MarkupNode]

    override init() {
        stack = [root]
        super.init()
    }

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
        qualifiedName: String?, attributes: [String: String] = [:]
    ) {
        let node = MarkupNode(name: name, attributes: attributes)
        stack[stack.count - 1].children.append(node)
        stack.append(node)
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        append(text: string)
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        append(text: String(decoding: CDATABlock, as: UTF8.self))
    }

    func parser(
        _ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?
    ) {
        if stack.count > 1 { stack.removeLast() }
    }

    private func append(text: String) {
        guard stack.count > 1 else { return }
        let parent = stack[stack.count - 1]
        if let last = parent.children.last, last.isText {
            last.text += text
        } else {
            parent.children.append(MarkupNode(text: text))
        }
    }
}
