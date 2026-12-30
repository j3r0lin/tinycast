import Testing

@testable import Tinycast

struct DictionaryTests {
    typealias Block = DictionaryEntry.Block
    typealias Run = DictionaryEntry.Run

    /// Trimmed from the New Oxford American record for `mango`, classes and whitespace intact.
    static let mango = """
        <html xmlns:d="http://www.apple.com/DTDs/DictionaryService-1.0.rng"><head/><body>\
        <d:entry id="m" d:title="mango" class="entry"><span class="hg x_xh0">\
        <span role="text" class="hw">man<span class="hsb"/>go </span>\
        <span d:syl="1" class="syl_txt">man·go<d:syl/></span><span dialect="AmE" class="prx"> | \
        <span d:prn="US" class="ph t_respell">ˈmaNGɡō<d:prn/></span> | </span></span>\
        <span class="sg"><span class="se1 x_xd0"><span role="text" class="posg x_xdh">\
        <span d:pos="1" class="pos"><span class="gp tg_pos">noun </span><d:pos/></span>\
        <span class="infg"><span class="gp tg_infg">(</span><span class="sy">plural </span>\
        <span class="inf">mangoes</span><span class="gp tg_infg">) </span></span></span>\
        <span class="se2 x_xd1 hasSn"><span class="gp x_xdh sn ty_label tg_se2">  1 </span>\
        <span class="msDict x_xd1sub t_first"><span d:def="1" role="text" class="df">a tropical fruit\
        <span class="gp tg_df">: </span><d:def/></span><span role="text" class="eg">\
        <span class="ex"> a ripe mango</span><span class="gp tg_eg">. </span></span></span>\
        <span class="msDict x_xd1sub hasSn t_subsense">\
        <span role="text" class="gp sn tg_msDict">  • </span>\
        <span role="text" class="lg"><span class="reg">informal </span></span>\
        <span role="text" class="df">a mango tree</span></span></span>\
        <span class="se2 x_xd1 hasSn"><span class="gp x_xdh sn ty_label tg_se2">  2 </span>\
        <span class="msDict x_xd1sub t_first"><span d:def="1" role="text" class="df">a hummingbird. \
        <d:def/></span><span role="text" class="note">Genus <span class="tx">Anthracothorax</span>\
        </span></span></span></span></span>\
        <span role="text" class="etym x_xo0"><span class="gp x_xoLblBlk ty_label tg_etym">ORIGIN </span>\
        <span class="x_xo1"><span class="dg"><span class="date">late 16th century</span></span>: \
        from <span class="la">Portuguese </span><span class="ff">manga</span>.</span></span>\
        </d:entry></body></html>
        """

    /// Trimmed from the Oxford Chinese record for `good`: the schema every Oxford pair shares.
    static let bilingual = """
        <d:entry xmlns:d="x" id="e_20131" d:title="good" class="entry"><span class="hwg">\
        <span d:dhw="1" role="text" class="hw">good<span class="gp tg_hw"> </span></span>\
        <span dialect="BrE" class="prx"><span class="gp tg_prx"> | </span><span class="gp tg_prx">BrE \
        </span><span class="ph">ɡʊd</span><span class="gp tg_prx">, </span></span>\
        <span dialect="AmE" class="prx"><span class="gp tg_prx">AmE </span><span class="ph">ɡʊd</span>\
        <span class="gp tg_prx"> | </span></span><span class="gp tg_hwg"> </span></span>\
        <span class="gramb hasSn"><span class="gp ty_label tg_gramb">A.</span>\
        <span class="gp tg_gramb"> </span><span class="ps">adjective</span><span class="frmg">\
        <span class="gp tg_frmg">(</span><span class="gr">comparative form </span>\
        <span class="frm">better</span><span class="gp tg_frmg">) </span></span>\
        <span class="semb hasSn"><span class="gp ty_label tg_semb">①</span><span class="gp tg_semb"> </span>\
        <span class="ind"><span class="gp tg_ind">(</span>enjoyable<span class="gp tg_ind">)</span></span>\
        <span class="trg"><span class="trans">好的 </span><span class="trans ty_pinyin">hǎo de </span>\
        <span class="co"><span class="gp tg_co">‹</span>book<span class="gp tg_co">›</span></span></span>\
        <span class="exg"><span class="ex">a good joke</span><span class="trg"><span class="trans">有趣的笑话 \
        </span></span></span><span class="xrg"> <span class="gp tg_xrg">→ </span>\
        <span class="xr">riddance</span> </span></span></span></d:entry>
        """

    /// Trimmed from the Oxford Spanish record for `casa`: a sense nested before its own text.
    static let nestedSenses = """
        <d:entry xmlns:d="x" class="entry"><span class="gramb"><span class="ps"> f  </span>\
        <span class="semb hasSn"><span class="gp ty_label tg_semb">1 </span>\
        <span class="semb hasSn"><span class="gp ty_label tg_semb">a </span><span class="trg">\
        <span class="ind"><span class="gp tg_ind">(</span>vivienda<span class="gp tg_ind">) </span></span>\
        <span class="trans">house </span></span></span><span class="semb hasSn">\
        <span class="gp ty_label tg_semb">b </span><span class="trg"><span class="trans">home</span>\
        </span></span></span></span></d:entry>
        """

    /// Trimmed from the Vietnamese record for `good`, whose examples carry a `▸` in an `sn`.
    static let bulletedExamples = """
        <d:entry xmlns:d="x" class="entry"><span class="gramb x_xd0"><span class="ps x_xdh">tính từ </span>\
        <span class="semb x_xd1 hasSn"><span class="sn x_xdh">1 </span><span class="trg x_xd2">\
        <span class="trans">tốt; hay </span></span><span class="exg x_xd2 hasSn"><span class="x_xdh">\
        <span class="sn">▸ </span><span class="ex">It’s good to talk. </span></span>\
        <span class="trg x_xd3"><span class="trans">Nên nói. </span></span></span></span></span></d:entry>
        """

    /// Trimmed from the Oxford American Writer's Thesaurus record for `good`.
    static let thesaurus = """
        <d:entry xmlns:d="x" class="entry"><span class="sg"><span class="se1"><span class="gp tg_se1">▶</span>\
        <span role="text" class="posg"><span class="pos"><span class="gp tg_pos">adjective</span></span></span>\
        <span class="se2"> <span class="gp ty_label tg_se2">  1 </span><span class="msThes t_core">\
        <span class="eg"><span class="ex">a good product</span><span class="gp tg_eg">: </span></span>\
        <span class="synList"><span class="syn t_core">fine<span class="gp tg_syn">, </span></span>\
        <span class="syn">superior</span></span></span></span></span></span></d:entry>
        """

    /// Trimmed from the Duden record for `Haus`, whose examples follow a definition with no colon.
    static let definitionThenExamples = """
        <d:entry xmlns:d="x" class="entry"><span class="se2"><span class="msDict">\
        <span role="text" class="df">Gebäude, das Menschen zum Wohnen dient </span>\
        <span role="text" class="eg"><span class="ex">ein großes Haus</span><span class="lbl"> | </span>\
        <span class="ex">das Haus seiner Eltern</span></span></span></span></d:entry>
        """

    /// The Apple Dictionary's record for `Siri`: the plain template, with no classes or entry span.
    static let plainTemplate = """
        <html xmlns:d="x"><body><d:entry id="Siri"><h1>Siri</h1>\
        <p>An intelligent personal assistant.</p><p>See also <a href="x"><b>Apple TV</b></a>.</p>\
        </d:entry></body></html>
        """

    /// Trimmed from the Korean record for `사랑`, whose spans abut and lead with their separator.
    static let abutting = """
        <d:entry xmlns:d="x" class="entry"><span class="gramb"><span class="semb">\
        <span class="trg"><span class="trans">love</span></span><span class="trg"><span class="gp">; </span>\
        <span class="trans">affection</span></span><span class="exg"><span class="ex">사랑의 신</span>\
        <span class="trg"><span class="trans">the god of love</span></span></span></span></span></d:entry>
        """

    // swiftlint:disable line_length
    /// Trimmed from the OALDPE record for `orca`: the head, one sense and its Word Origin.
    static let oaldpeOrca = """
        <oaldpe class="oaldpe"><div class="oald oald-entry-root visible" id="entryContent"><div class="entry" id="orca">\
        <div class="top-container"><div class="top-g" id="orca_topg_1"><div class="webtop">\
        <h1 class="headword" headword="orca" id="orca_h_1" syllable="or·ca">orca</h1> <span class="pos">noun</span>\
        <span class="phonetics"> <div class="phons_br">\
        <a class="sound audio_play_button pron-uk icon-audio" href="javascript:new Audio(&quot;orca__gb_1.mp3&quot;).play();" style="cursor: pointer" valign="top">\
        </a><span class="phon">/ˈɔːkə/</span></div> <div class="phons_n_am">\
        <a class="sound audio_play_button pron-us icon-audio" href="javascript:new Audio(&quot;orca__us_1.mp3&quot;).play();" style="cursor: pointer" valign="top">\
        </a><span class="phon">/ˈɔːrkə/</span></div></span>\
        <div class="variants" id="orca_vgs_1" type="vf">(also <span class="v-g" id="orca_vg_1">\
        <span class="v" id="orca_v_1">killer whale</span></span>)</div></div></div></div><ol class="sense_single">\
        <li class="sense" id="orca_sng_2"><span class="iteration single">❑</span><span class="sensetop">\
        <span class="def">a black and white <a class="Ref" href="x-dictionary:d:whale" title="whale definition">\
        <span class="ndv">whale</span></a> that eats meat</span><deft><chn>逆戟鲸；虎鲸；杀人鲸</chn></deft></span>\
        <div class="collapse"><span class="unbox" id="orca_unbox_1" unbox="wordorigin">\
        <span class="box_title">Word Origin<unboxx><chn>词源</chn></unboxx></span><span class="body">\
        <span class="p">late 20th cent.: from Latin, denoting a kind of whale.<ubx><chn><ai>20世纪末：源自拉丁语，指鲸鱼的一种。</ai>\
        </chn></ubx></span></span></span></div> </li></ol></div></div>
        <div class="pseudo-footer" style="display: none;">\
        <a class="entry-link-placeholder" href="x-dictionary:d:placeholder"></a></div></oaldpe>
        """

    /// Trimmed from the OALDPE record for `serendipity`: a single sense with an example.
    static let oaldpeSerendipity = """
        <oaldpe class="oaldpe"><div class="oald oald-entry-root visible" id="entryContent">\
        <div class="entry" id="serendipity"><div class="top-container"><div class="top-g" id="serendipity_topg_1">\
        <div class="webtop">\
        <h1 class="headword" headword="serendipity" id="serendipity_h_1" syllable="ser·en·dip·i·ty">serendipity</h1> <span class="pos">noun</span>\
        <span class="phonetics"> <div class="phons_br">\
        <a class="sound audio_play_button pron-uk icon-audio" href="javascript:new Audio(&quot;serendipity__gb_1.mp3&quot;).play();" style="cursor: pointer" valign="top">\
        </a><span class="phon">/ˌserənˈdɪpəti/</span></div> <div class="phons_n_am">\
        <a class="sound audio_play_button pron-us icon-audio" href="javascript:new Audio(&quot;serendipity__us_2.mp3&quot;).play();" style="cursor: pointer" valign="top">\
        </a><span class="phon">/ˌserənˈdɪpəti/</span></div></span><span class="grammar">[uncountable]</span></div></div>\
        </div><ol class="sense_single"><li class="sense" id="serendipity_sng_1"><span class="iteration single">❑</span>\
        <span class="sensetop">\
        <span class="def">the fact of something interesting or pleasant happening by chance</span><deft>\
        <chn>巧事；机缘凑巧</chn></deft></span><ul class="examples"><li class="">\
        <span class="x">Meeting her like that, and there of all places, was true serendipity!<xt><chn>\
        <ai>就这样遇见她，而且是在任何地方，真是机缘巧合！</ai></chn></xt></span></li></ul><div class="collapse">\
        <span class="unbox" id="serendipity_unbox_1" unbox="wordorigin"><span class="box_title">Word Origin<unboxx>\
        <chn>词源</chn></unboxx></span><span class="body">\
        <span class="p">1754: coined by Horace Walpole, suggested by <span class="ei">The Three Princes of Serendip</span>, the title of a fairy tale in which the heroes “were always making discoveries, by accidents and sagacity, of things they were not in quest of”.<ubx>\
        <chn><ai>1754 年：由霍勒斯·沃波尔 (Horace Walpole) 在《塞伦迪普三王子》的建议下创造，这是一个童话故事的标题，故事中的英雄们“总是通过偶然和智慧发现他们并不追求的事物”。</ai></chn>\
        </ubx></span></span></span></div> </li></ol></div></div>
        <div class="pseudo-footer" style="display: none;">\
        <a class="entry-link-placeholder" href="x-dictionary:d:placeholder"></a></div></oaldpe>
        """

    /// Trimmed from the OALDPE record for `run`: the first two senses of a sense group.
    static let oaldpeRun = """
        <oaldpe class="oaldpe"><div class="oald oald-entry-root visible" id="entryContent">\
        <div class="entry" id="run_1"><div class="top-container"><div class="top-g" id="run_topg_2"><div class="webtop">\
        <h1 class="headword" id="run_h_1" ox3000="y">run</h1> <span class="pos">verb</span>\
        <span class="phonetics"> <div class="phons_br">\
        <a class="sound audio_play_button pron-uk icon-audio" href="javascript:new Audio(&quot;run__gb_1.mp3&quot;).play();" style="cursor: pointer" valign="top">\
        </a><span class="phon">/rʌn/</span></div> <div class="phons_n_am">\
        <a class="sound audio_play_button pron-us icon-audio" href="javascript:new Audio(&quot;run__us_1.mp3&quot;).play();" style="cursor: pointer" valign="top">\
        </a><span class="phon">/rʌn/</span></div></span></div></div></div><ol class="senses_multiple">\
        <span class="shcut-g" id="run_sngs_1"> <h2 class="shcut" id="run_shcut_1">move fast on foot<shcut><chn>奔跑</chn>\
        </shcut></h2><li cefr="a1" class="sense" id="run_sng_1" ox3000="y" sensenum="1"><span class="iteration">1</span>\
        <span class="sensetop"><div class="symbols">\
        <a href="x-dictionary:d:@wordlists_oxford3000-5000_dataset=english&amp;list=ox3000&amp;level=a1">\
        <span class="ox3ksym_a1"> </span></a></div>\
        </span> <span class="grammar">[intransitive]</span> <span class="def">to move using your legs, going faster than when you walk</span>\
        <deft><chn>跑；奔跑</chn></deft><ul class="examples"><li class="">\
        <span class="x">Can you run as fast as Mike?<a class="sound audio_play_button pron-uk icon-audio app" href="javascript:new Audio(&quot;_run%23_gbs_1.mp3&quot;).play();">\
        </a>\
        <a class="sound audio_play_button pron-us icon-audio app" href="javascript:new Audio(&quot;_run%23_uss_1.mp3&quot;).play();">\
        </a><xt><chn>你能和迈克跑得一样快吗？</chn></xt></span></li><li class="">\
        <span class="x">They turned and ran when they saw us coming.<a class="sound audio_play_button pron-uk icon-audio app" href="javascript:new Audio(&quot;_run%23_brs_25.mp3&quot;).play();">\
        </a>\
        <a class="sound audio_play_button pron-us icon-audio app" href="javascript:new Audio(&quot;_run%23_uss_25.mp3&quot;).play();">\
        </a><xt><chn>他们看见我们过来，转身就跑。</chn></xt></span></li></ul></li>\
        <li cefr="a1" class="sense" id="run_sng_2" ox3000="y" sensenum="2"><span class="iteration">2</span>\
        <span class="sensetop"><div class="symbols">\
        <a href="x-dictionary:d:@wordlists_oxford3000-5000_dataset=english&amp;list=ox3000&amp;level=a1">\
        <span class="ox3ksym_a1"> </span></a></div>\
        </span> <span class="grammar">[transitive]</span> <span class="cf">run something</span> <span class="def">to travel a particular distance by running</span>\
        <deft><chn>跑（某段距离）</chn></deft><ul class="examples"><li class="">\
        <span class="x">Who was the first person to <span class="eb">run a mile</span> in under four minutes?<a class="sound audio_play_button pron-uk icon-audio app" href="javascript:new Audio(&quot;_run%23_gbs_2.mp3&quot;).play();">\
        </a>\
        <a class="sound audio_play_button pron-us icon-audio app" href="javascript:new Audio(&quot;_run%23_uss_2.mp3&quot;).play();">\
        </a><xt><chn>是谁第一个用了不到四分钟跑完一英里？</chn></xt></span></li></ul></li></span></ol></div></div></oaldpe>
        """

    // swiftlint:enable line_length

    static let mangoBlocks: [Block] = [
        .headword("man·go", homograph: nil, pronunciation: "ˈmaNGɡō"),
        .partOfSpeech([
            Run(text: "noun ", style: .label), Run(text: "(", style: .plain),
            Run(text: "plural ", style: .label), Run(text: "mangoes", style: .strong),
            Run(text: ")", style: .plain)
        ]),
        .sense(
            number: "1",
            [Run(text: "a tropical fruit: ", style: .plain), Run(text: "a ripe mango.", style: .example)]),
        .subsense([Run(text: "informal ", style: .label), Run(text: "a mango tree", style: .plain)]),
        .sense(number: "2", [Run(text: "a hummingbird.", style: .plain)]),
        .note([Run(text: "Genus ", style: .plain), Run(text: "Anthracothorax", style: .italic)]),
        .section("ORIGIN"),
        .paragraph([
            Run(text: "late 16th century: from Portuguese ", style: .plain),
            Run(text: "manga", style: .italic), Run(text: ".", style: .plain)
        ])
    ]

    @Test func anOALDPEEntryReadsItsHeadwordSensesAndOrigin() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.oaldpeOrca) == [
                .headword("orca", homograph: nil, pronunciation: "BrE /ˈɔːkə/, AmE /ˈɔːrkə/"),
                .partOfSpeech([
                    Run(text: "noun", style: .label), Run(text: " (also ", style: .plain),
                    Run(text: "killer whale", style: .strong), Run(text: ")", style: .plain)
                ]),
                .sense(
                    number: nil,
                    [Run(text: "a black and white whale that eats meat 逆戟鲸；虎鲸；杀人鲸", style: .plain)]),
                .section("Word Origin 词源"),
                .paragraph([
                    Run(
                        text: "late 20th cent.: from Latin, denoting a kind of whale. 20世纪末：源自拉丁语，指鲸鱼的一种。",
                        style: .plain)
                ])
            ])
    }

    @Test func anOALDPEExampleStaysOnItsOwnLineBelowItsSense() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.oaldpeSerendipity) == [
                .headword("serendipity", homograph: nil, pronunciation: "/ˌserənˈdɪpəti/"),
                .partOfSpeech([Run(text: "noun [uncountable]", style: .label)]),
                .sense(
                    number: nil,
                    [
                        Run(
                            text: "the fact of something interesting or pleasant happening by chance 巧事；机缘凑巧",
                            style: .plain)
                    ]),
                .example([
                    Run(
                        text: "Meeting her like that, and there of all places, was true serendipity!",
                        style: .example),
                    Run(text: " 就这样遇见她，而且是在任何地方，真是机缘巧合！", style: .plain)
                ]),
                .section("Word Origin 词源"),
                .paragraph([
                    Run(
                        text: "1754: coined by Horace Walpole, suggested by ",
                        style: .plain),
                    Run(text: "The Three Princes of Serendip", style: .italic),
                    Run(
                        text: ", the title of a fairy tale in which the heroes “were always making discoveries, "
                            + "by accidents and sagacity, of things they were not in quest of”."
                            + " 1754 年：由霍勒斯·沃波尔 (Horace Walpole) 在《塞伦迪普三王子》的建议下创造，这是一个童话故事的标题，"
                            + "故事中的英雄们“总是通过偶然和智慧发现他们并不追求的事物”。",
                        style: .plain)
                ])
            ])
    }

    @Test func anOALDPESenseGroupSplitsIntoNumberedSensesWithTheirExamples() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.oaldpeRun) == [
                .headword("run", homograph: nil, pronunciation: "/rʌn/"),
                .partOfSpeech([Run(text: "verb", style: .label)]),
                .section("move fast on foot 奔跑"),
                .sense(
                    number: "1",
                    [
                        Run(text: "[intransitive]", style: .label),
                        Run(text: " to move using your legs, going faster than when you walk 跑；奔跑", style: .plain)
                    ]),
                .example([
                    Run(text: "Can you run as fast as Mike?", style: .example),
                    Run(text: " 你能和迈克跑得一样快吗？", style: .plain)
                ]),
                .example([
                    Run(text: "They turned and ran when they saw us coming.", style: .example),
                    Run(text: " 他们看见我们过来，转身就跑。", style: .plain)
                ]),
                .sense(
                    number: "2",
                    [
                        Run(text: "[transitive] run something", style: .label),
                        Run(text: " to travel a particular distance by running 跑（某段距离）", style: .plain)
                    ]),
                .example([
                    Run(
                        text: "Who was the first person to run a mile in under four minutes?", style: .example),
                    Run(text: " 是谁第一个用了不到四分钟跑完一英里？", style: .plain)
                ])
            ])
    }

    @Test func everyStructuralSpanBecomesOneBlock() {
        #expect(DictionaryMarkup.blocks(fromXHTML: Self.mango) == Self.mangoBlocks)
    }

    @Test func brokenMarkupReadsAsNothing() {
        #expect(DictionaryMarkup.blocks(fromXHTML: "<html><body").isEmpty)
    }

    @Test func aHomographNumberAndEveryPronunciationStayOnTheHeadword() {
        let blocks = DictionaryMarkup.blocks(
            fromXHTML: """
                <d:entry xmlns:d="x" class="entry"><span class="hg"><span class="hw">light\
                <span class="gp ty_hom tg_hw"> 1 </span></span><span class="pr"> | \
                <span class="ph">līt</span>, <span class="ph">lite</span> | </span></span></d:entry>
                """)
        #expect(blocks == [.headword("light", homograph: "1", pronunciation: "līt, lite")])
    }

    @Test func aBilingualEntrySplitsIntoOneLinePerExample() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.bilingual) == [
                .headword("good", homograph: nil, pronunciation: "BrE ɡʊd, AmE ɡʊd"),
                .partOfSpeech([
                    Run(text: "A. ", style: .plain), Run(text: "adjective", style: .label),
                    Run(text: " (", style: .plain), Run(text: "comparative form ", style: .label),
                    Run(text: "better", style: .strong), Run(text: ")", style: .plain)
                ]),
                .sense(
                    number: "①",
                    [
                        Run(text: "(enjoyable)", style: .label), Run(text: " 好的 ", style: .plain),
                        Run(text: "hǎo de ‹book›", style: .label)
                    ]),
                .example([Run(text: "a good joke", style: .example), Run(text: " 有趣的笑话", style: .plain)]),
                .paragraph([Run(text: "→ riddance", style: .plain)])
            ])
    }

    @Test func aNestedSenseSharesItsParentsNumberUntilItsParentHasText() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.nestedSenses) == [
                .partOfSpeech([Run(text: "f", style: .label)]),
                .sense(
                    number: "1 a",
                    [Run(text: "(vivienda) ", style: .label), Run(text: "house", style: .plain)]),
                .sense(number: "b", [Run(text: "home", style: .plain)])
            ])
    }

    @Test func abuttingSpansGetAWordBreakNeverOneAheadOfPunctuation() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.abutting) == [
                .paragraph([Run(text: "love; affection", style: .plain)]),
                .example([Run(text: "사랑의 신", style: .example), Run(text: " the god of love", style: .plain)])
            ])
    }

    @Test func anExamplesBulletNeverReadsAsASenseNumber() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.bulletedExamples) == [
                .partOfSpeech([Run(text: "tính từ", style: .label)]),
                .sense(number: "1", [Run(text: "tốt; hay", style: .plain)]),
                .example([
                    Run(text: "It’s good to talk. ", style: .example), Run(text: "Nên nói.", style: .plain)
                ])
            ])
    }

    @Test func aThesaurusSenseTakesItsLabelAsItsNumber() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.thesaurus) == [
                .partOfSpeech([Run(text: "adjective", style: .label)]),
                .sense(
                    number: "1",
                    [
                        Run(text: "a good product: ", style: .example),
                        Run(text: "fine, superior", style: .plain)
                    ])
            ])
    }

    @Test func examplesAfterADefinitionWithNoColonStartTheirOwnLine() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.definitionThenExamples) == [
                .sense(number: nil, [Run(text: "Gebäude, das Menschen zum Wohnen dient", style: .plain)]),
                .example([Run(text: "ein großes Haus | das Haus seiner Eltern", style: .example)])
            ])
    }

    @Test func thePlainTemplateReadsItsHeadingAndParagraphs() {
        #expect(
            DictionaryMarkup.blocks(fromXHTML: Self.plainTemplate) == [
                .headword("Siri", homograph: nil, pronunciation: nil),
                .paragraph([Run(text: "An intelligent personal assistant.", style: .plain)]),
                .paragraph([Run(text: "See also Apple TV.", style: .plain)])
            ])
    }

    @Test func plainTextSplitsIntoPronunciationAndOneParagraphPerBullet() {
        let entry = DictionaryEntry(
            term: "hello",
            plainText: "hello hel·lo | həˈlō | used as a greeting. • used to attract attention.")
        #expect(
            entry.blocks == [
                .headword("hello", homograph: nil, pronunciation: "həˈlō"),
                .paragraph([Run(text: "used as a greeting.", style: .plain)]),
                .paragraph([Run(text: "used to attract attention.", style: .plain)])
            ])
    }

    @Test func plainTextWithNoPipesIsAllBody() {
        #expect(
            DictionaryEntry(term: "x", plainText: "a letter").blocks == [
                .headword("x", homograph: nil, pronunciation: nil),
                .paragraph([Run(text: "a letter", style: .plain)])
            ])
    }

    @Test func theCopyKeepsOneLinePerBlock() {
        #expect(
            DictionaryEntry(term: "mango", blocks: Self.mangoBlocks).text == """
                man·go | ˈmaNGɡō |
                noun (plural mangoes)
                1 a tropical fruit: a ripe mango.
                • informal a mango tree
                2 a hummingbird.
                Genus Anthracothorax

                ORIGIN
                late 16th century: from Portuguese manga.
                """)
    }
}
