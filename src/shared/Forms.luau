--!strict
-- Evolved drawings, in the same order as Sprites.List. Only the LEFT half is drawn;
-- the right half is mirrored. "mid" is 12x12 (4-Bit, 8-Bit), "big" is 16x16 (16-Bit and up).
-- .=empty #=outline a=main s=main shaded h=main lit b=second d=second shaded w=white e=eye
-- y=gold r=red m=sky blue l=leaf k=steel n=brown
local Forms = {}

export type Form = { mid: { string }, big: { string } }

Forms.List = {
	{ -- Blip
		mid = { "......", "....##", "..##ha", ".#hhaa", ".#haaa", "#haaea", "#aaaea", "#aaaaa", "#aaaa#", "#saaab", "#sssss", ".#####" },
		big = { "........", "......##", "....##hh", "...#hhaa", "..#hhaaa", "..#haaaa", ".#haawea", ".#haaeea", "##aaaaaa", "#a#abaaa", "#aaaa###", "#saaa#bb", ".#saaa##", ".#ssaaaa", "#ss#sss#", ".##.###." },
	},
	{ -- Bunbyte
		mid = { ".##...", "#ab#..", "#ab#..", "#ab###", ".#aaaa", "#haaaa", "#haeaa", "#aaeab", "#baaa#", ".#aaaw", "#awsaa", ".##.##" },
		big = { ".##.....", "#ab#....", "#abb#...", "#abb#...", ".#ab####", ".#haaaaa", "#haaaaaa", "#haaweaa", "#haaeeab", "#bbaaaa#", ".#saaaww", "..######", ".#hawwww", "#aaswwww", "#aassaas", ".###.###" },
	},
	{ -- Cactibit
		mid = { "....bb", "....b#", "...#aa", "##.#ha", "#a##ea", "#a##ea", "#aaaaa", ".##aa#", "...#ab", "...#sa", "...#sa", "....##" },
		big = { "......bb", ".....bwb", ".....bbd", "....##aa", "...#haaa", ".b.#hasa", "##.#aasa", "#a##weaa", "#a##eeaa", "#aa#aaaa", "#saaaa##", ".##aasbb", "b..#asaa", "...#ssaa", "..#nnnnn", "..######" },
	},
	{ -- Scorpixel
		mid = { "#.#..b", "#b#..b", ".#b..#", "..#.#a", "..##aa", ".#haaa", "#aaeaa", ".#aeaa", "#.#sas", "#.#ss#", ".#.###", "#..#.." },
		big = { ".#..#...", "#b##b#.b", "#bb#b#bb", "#bbbb#b#", ".#bb#.#a", "..#a#.#a", "..#a##aa", "...#haaa", "..#haaaa", ".#haweaa", "#.#aeeaa", ".##aaaaa", "#.#sa#b#", ".##ssaaa", "#..#ssss", "#.#.####" },
	},
	{ -- Pingwin
		mid = { "...###", "..#aaa", ".#haaa", ".#awwa", "#aweww", "#awewb", "#aawbb", "#a#www", "#a#www", ".##www", "..#sww", "..bbb#" },
		big = { ".....###", "...##aaa", "..#haaaa", "..#aaaaa", ".#aawwwa", ".#awewww", ".#aweewb", ".#aawwbb", "..#rrrrr", ".#arrrrr", "#aa#wwww", "#aa#wwww", "#s#wwwww", ".##swwww", "..#sssww", "..bbbb##" },
	},
	{ -- Yetibyte
		mid = { ".#....", "#w#.##", "#ww#aa", ".#aaaa", "#aabbb", "#abbeb", "#abbeb", "aabbbb", "aaab##", "#aabww", ".#ssaa", ".###.#" },
		big = { ".##.....", "#ww#....", "#www####", ".##aaaaa", "..#aaaaa", ".#aabbbb", ".#abbbbb", "##abweeb", "#aabbeeb", "#aabbbbb", "aaab####", "aasabwbw", "aasaabbb", "#s#saaaa", ".#.#ssas", "..####.#" },
	},
	{ -- Emberbug
		mid = { "#.....", ".#..b.", "..#.##", "...#aa", "..#aaa", ".#aeaa", "##aeaa", ".#aaaa", "#aabba", "#abaab", ".#saab", "..####" },
		big = { "#.......", "b#....bb", ".##..#bw", "...##aab", "...#haaa", "..#aweaa", ".##aeeaa", "#b#aaaa#", "#bb##a##", "#bab#aab", "#baab#ab", "#dbaab#b", ".#dbaab#", ".#ddbaa#", "..#ddba#", "...#####" },
	},
	{ -- Magmaw
		mid = { "#b....", "#bb###", ".#baaa", "#aaaaa", "#a##aa", "#aabea", "#aaaaa", "##wbwb", "#bbbbb", "#wbwbw", "#ssass", ".#####" },
		big = { "..b...bb", ".#b#.bwb", "#bb##bbb", "#ab#abab", ".#aabaab", "#haaaaaa", "#ha##aaa", "#aabw#aa", "#aabbaaa", "#aaaaaaa", "##w#w#w#", "#bbbbbbb", "#bwbbwbb", "#w#w#w#w", "#ssasssa", ".#######" },
	},
	{ -- Joystix
		mid = { "....##", "...#aa", "...#ha", "...#aa", "....##", "....#s", ".#####", "#bbbbb", "#bbebb", "#bbeb#", "#dddda", ".#####" },
		big = { "..######", ".#aaaaaa", ".#awwaww", ".#aaaaaa", ".#######", ".#bbbbbb", ".#bbwebb", ".#bbeebb", ".#bbbb##", ".#bbbbbb", "########", "#ayaarra", "#sssssss", ".#aaaaaa", ".#as#aaa", ".#######" },
	},
	{ -- Invadot
		mid = { ".#....", "..#...", "..#aaa", ".aaaaa", ".aeeaa", "aaeeaa", "aaaaab", "a.aabb", "a.saaa", "a.a...", "..aa..", ".aa..." },
		big = { "......##", ".....#ww", "....#wmm", "....#mem", "...#mmem", "...#mmmm", ".#######", "#haaaaaa", "haaaaaaa", "#ybaybay", ".#ssssss", "..##a##a", "...a.#bb", "..a...bb", ".aa...bw", "......bw" },
	},
	{ -- Froglitch
		mid = { ".###..", "#wee#.", "#wee##", "#aaaaa", "#haaaa", "#a#aaa", "#aa###", "b#aabb", "#a#wwb", "#aawww", "#sa#ww", "###.##" },
		big = { "..####..", ".#wwww#.", ".#weew#.", ".#weew##", "..#aaaaa", ".#haaaaa", "#haaaaaa", "#a#aaaaa", "#aa#####", "#aaabbbb", ".##aabbb", "#a##wwbb", "#aa#wwww", "#saa#www", "#sssa#ww", "##.##.##" },
	},
	{ -- Snaketh
		mid = { "...###", "..#aaa", ".#baaa", "#bbaea", "#bdaea", "#bdaaa", ".#bda#", "..#bdr", "...#aa", ".###bb", "#aabaa", ".#####" },
		big = { "....####", "...#haaa", ".##bhaaa", "#bbbaaaa", "#bdbawea", "#bdbaeea", "#bddaaaa", ".#bdda#a", ".#bbdawr", "..#bbdar", "...#aabb", "....#aaa", ".####abb", "#haaa#aa", "#sabbaab", ".#######" },
	},
	{ -- Cumulo
		mid = { "....##", "..##ww", ".#wwww", "#wwaaa", "#waaaa", "#aaeaa", "#abeaa", "#aaaa#", ".#bbaa", "..####", "..m..m", ".m..m." },
		big = { ".....###", "..###www", ".#wwwwww", "#wwwwaaa", "#wwaaaaa", "#waaweaa", "#waaeeaa", "#aabaaaa", "#aaaaa##", ".#bbaabb", "..######", "....yy..", "..m.yyy.", ".m...yy.", "....yy.m", "....y.m." },
	},
	{ -- Wingling
		mid = { "....yy", "......", "#...##", "w#.#aa", "ww##ha", "www#ea", "bww#aa", ".bw#ab", "..b#aa", "....#s", "....#a", ".....#" },
		big = { ".....yyy", "........", "##...###", "#w#.#haa", "#ww##haa", "wwww#wea", "wwwb#eea", "#wwwb#ab", "#wwwwb#a", ".#bwww#a", "..#bww#a", "#..#bb#s", ".#w#.#aa", "..##.#sa", "......#a", ".......#" },
	},
	{ -- Voidling
		mid = { "#.....", "b#....", "ab####", ".#aaaa", "#aaaaa", "#awwaa", "#aweaa", "#aaaa#", ".#aabb", "..#saa", ".#s#sa", ".#..#." },
		big = { "#.......", "b#......", "bb#.....", "#bb#####", ".#baaaaa", "..#aaaaa", ".#aawwaa", "##awweaa", "#a#aweaa", "#aaaaaaa", ".##aa#b#", "...#abbb", "..#aaabb", ".#sa#saa", "#s#..#sa", ".#....#s" },
	},
	{ -- Null King
		mid = { "b...bb", "bb.bbr", "bbbbbb", "dddddd", "#aaaaa", "#aweea", "#aaeea", "#aaaaa", "#a#w#w", "#sa###", ".#ssss", "..####" },
		big = { "b...b..b", "bb.bb.bb", "bbbbbbbr", "bbbbbbbb", "dddddddd", ".#aaaaaa", ".#awwaaa", ".#aweeaa", ".#aaeeaa", ".#aaaaa#", ".#a#w#w#", "..#a####", ".##saaaa", "#bb#ssss", "#bbbb###", "########" },
	},
	{ -- Shroomp
		mid = { "...###", ".##aaa", "#aawwa", "#aawwa", "#waaaa", "#aaasw", "######", "..#bbb", "..#beb", "..#beb", "..#dbb", "...###" },
		big = { "....####", "..##haaa", ".#haawwa", "#haaawwa", "#awwaaaa", "#awwaaaw", "#saaaasw", "#sssssss", "########", "..#bbbbb", ".##bwebb", "#b#beebb", "#bbbbb##", ".##dbbrr", "..#ddbbb", "..##.###" },
	},
	{ -- Mummbit
		mid = { "..####", ".#aaaa", "#ssaaa", "#aaass", "######", "##bb##", "######", "#aassa", ".#aaas", "#a#saa", "#a#ass", ".##.##" },
		big = { ".....##y", "..###yyy", ".#ymymym", ".#ymymym", "#ymaaaaa", "#ymssaaa", "#ym#####", "#ym#bb##", "#ym#####", "#ymaasss", "#ym#aaas", ".##aassa", "#aa#yyyy", "#sa#aass", ".##ssaaa", "..###.##" },
	},
	{ -- Frostag
		mid = { "b.b...", "bb.b..", ".bbb..", "...b##", "##.#aa", "#a#haa", ".##eaa", "..#eaa", "..#aww", "...#ww", "...#w#", "....##" },
		big = { "b..b....", "b.bb..b.", "bbb..bb.", ".bb.bb..", "..bbb...", "...bb###", "##..#haa", "#a##haaa", ".#aaweaa", "..##eeaa", "...#aaaa", "...#awww", "....#ww#", "..b#wwww", ".bbb#www", "..bbb###" },
	},
	{ -- Cinderfox
		mid = { "##....", "#a#...", "#ba#..", "#baa##", "#aaaaa", "#haaaa", "#aaeaa", "#waeea", ".#wwaa", "..#www", "...#w#", "....##" },
		big = { "##......", "#a#...rr", "#ba#.ryy", "#bba##aa", "#baaaaaa", "#haaaaaa", "#aaweaaa", "#waeeaaa", "#wwaaaaa", ".#wwwwaa", "..#wwww#", "r..#www#", "rr.#bwww", "ryr#bbww", ".rr#abba", "..######" },
	},
	{ -- Robyte
		mid = { ".....r", ".....#", ".#####", "#haaaa", "#a####", "#a#bb#", "#a####", "#aaaaa", "##asws", "#a####", "#s#aab", ".##.##" },
		big = { "......rr", "......##", "..######", ".#haaaaa", "##a#####", "#ra#bb##", "#ra#bb##", "##a#####", ".#aaaaaa", ".#sswsws", "..######", "###aaaaa", "#a#arrbb", "#a#aaabb", "#s#sssss", ".##.####" },
	},
	{ -- Oculag
		mid = { "...###", ".##www", "#waaaa", "#aaabb", "#aabbe", "#aabee", "#raabb", ".#raaa", "..####", ".b.b.b", "b..b.b", ".b..b." },
		big = { "b......b", "..b.####", "...##www", ".b#wwaaa", "b.#waaaa", ".##aabbb", "b#raabbd", ".#aabbee", "b#aabbew", ".#raabbd", "..#aabbb", "..#sraaa", "...##sss", ".b.b####", "b.b.b.bb", ".b.b.b.b" },
	},
	{ -- Skydrake
		mid = { "b.....", "bb....", ".#b###", "..#aaa", "#.#haa", "a##eea", "aa#aea", "#a#aaa", ".##ab#", "..#bbb", "..#abb", "..##.#" },
		big = { "b.......", "bb......", ".bb.####", "..b#haaa", "#..#aaaa", "a#.#weaa", "aa##eeaa", "aaa#aaaa", "saa#ab#b", "#saa#bbb", ".#sa#w#w", "#..##bbb", ".#aa#bbb", "..#sabbb", "..#ssabb", "..###.##" },
	},
	{ -- Reaperror
		mid = { "...###", ".##aaa", "#haaaa", "#aabbb", "#abbbb", "#ab##b", "#ab#rb", "#abbb#", "#aa#b#", ".#aaaa", "#ss#sa", ".#..#." },
		big = { "....####", "..##haaa", ".#haaaaa", "#haa####", "#aa#bbbb", "#a#bbbbb", "#a#b##bb", "#a#b#r#b", "#a#bbbb#", "#aa#bbb#", "#haa#b#b", "b#aaa###", "#bb#aaaa", ".##ssaas", ".#ss#ssa", "..#...#." },
	},
} :: { Form }

-- Worn on top of the head (full width, not mirrored).
Forms.SmallHats = {
	{ "rr..rr", "rryyrr", "rr..rr" }, -- bow
	{ ".yy.", ".mm.", "mrrm", "rmmr" }, -- party hat
	{ "rr", "rr", "##", "##" }, -- antenna
	{ ".####.", ".####.", ".rrrr.", "######" }, -- top hat
	{ "ll..ll", ".llll.", "..ll.." }, -- sprout
	{ ".mmmm.", "mmwwmm", "mmmmmm" }, -- cap
} :: { { string } }
Forms.BigHats = {
	{ "w........w", "wwkkkkkkww", ".wkkyykkw." }, -- viking helmet
	{ ".yyyyyy.", "y......y", ".yyyyyy.", "........" }, -- halo
	{ "....mm....", "...mmmm...", "...mymm...", "..mmmmmm..", "mmmmmmmmmm" }, -- wizard hat
	{ ".rr.", "rrrr", "ryyr", "ryyr" }, -- mohawk
	{ "..r.....", "..rr.r..", ".ryyrrr.", ".ryyyyr." }, -- flame
	{ "...nnnnnn...", "...nnnnnn...", "...rrrrrr...", "nnnnnnnnnnnn" }, -- cowboy hat
} :: { { string } }
Forms.Crowns = {
	{ "y...yy...y", "yy.yyyy.yy", "yyyyyyyyyy", "yyryymyyry" }, -- royal crown
	{ "y..........y", "yy........yy", ".yy..rr..yy.", ".yyyyrryyyy.", "..yyyyyyyy.." }, -- golden horns
	{ "....mm....", "...mwmm...", "y..mmmm..y", "yy.ymmy.yy", ".yyyyyyyy." }, -- crystal crest
} :: { { string } }

-- Left wing; the right one is mirrored.
Forms.Wings = {
	{ "ww.....", "www....", "wwwww..", ".wwwwww", "..wwwww", "wwwwwww", ".wwwwww", "...wwww", "....ww." }, -- feather
	{ "#......", "b#.....", "bb##...", "bbbb##.", "bbbbbb#", "b#bb#bb", "#..b#.b", "...#..#" }, -- bat
	{ "....m..", "m...mm.", "mm..mmm", ".mm.mmm", "..mmmmm", "mmmmmmm", ".mmmm.m", "..m...." }, -- crystal
} :: { { string } }

return Forms
