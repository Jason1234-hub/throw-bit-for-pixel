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
	{ -- Buzzbit
		mid = { "#.....", ".#....", "..#.##", "..##aa", "..#haa", ".w#aea", "ww#aaa", "www#bb", ".ww#aa", "...#bb", "....#a", ".....#" },
		big = { "b#......", ".b#.....", "..#.####", "...#haaa", "..#haaaa", "..#aweaa", ".w#aeeaa", "www#aaa#", "wwww#bbb", "wmww#bbb", "wwmw#aaa", ".www#bbb", "..ww#bbb", "....#saa", ".....#bb", "......##" },
	},
	{ -- Hootix
		mid = { "#.....", "a#..##", "aa##aa", "#awwwa", "#wwewa", "#wwwab", "#awaab", "#aaaaa", "#sawaw", "#saawa", ".#sawa", "..bb##" },
		big = { "#.......", "a#......", "ha#..###", "haa##aaa", "#haaaaaa", "#awwwwaa", "#wweewwa", "#wweewab", "#wwwwwab", "#sawwaad", "#saaaaaa", "#ssawaaw", "#sssawaa", ".#ssaaaw", "..#ssaaa", "..bbb###" },
	},
	{ -- Sunbyte
		mid = { "b....b", ".b...b", "..b###", "..#aaa", ".#haaa", "b#aeaa", ".#aeaa", "b#baaa", ".#aa##", "..#saa", ".b.###", "b....b" },
		big = { "b......b", "bb....bb", ".bb..#bb", "..b#####", "...#haaa", "..#haaaa", "..#aweaa", "bb#aeeaa", "bb#aaaaa", "..#bbaaa", "..#aa###", "..#saarr", "...#ssaa", "..b#####", "bb....bb", "b......b" },
	},
	{ -- Pyrabit
		mid = { ".....#", ".....#", "....#h", "....#a", "...#ha", "...#bb", "..#bwe", "..#abb", ".#haaa", ".#####", "#hassa", "######" },
		big = { ".......y", "......#y", "......#h", ".....#ha", ".....#aa", "....####", "....#abb", "...#abww", "...#bwwe", "..#habww", "..#haabb", ".#######", ".#haasaa", "#haaasaa", "#haaasss", "########" },
	},
	{ -- Walrusk
		mid = { "...###", ".##haa", "#haaaa", "#aaaaa", "#aaeaa", "#aaabb", "#abbb#", "#bdbbb", "#bbwbb", ".#aw#a", "#ssw#s", "###w##" },
		big = { "....####", "..##haaa", ".#haaaaa", ".#haaaaa", "#haaweaa", "#aaaeeaa", "#aaabbbb", "#aabbbb#", "#abdbdbb", "#abbbbbb", "#aabwwb#", "##aaww##", "#s#aww#a", "#ss#ww#a", "###sww#s", ".#######" },
	},
	{ -- Snobit
		mid = { "...###", "...###", "...rrr", ".#####", "..#haa", "..#eaa", "..#aab", "..#rrr", "n.#aaa", ".n#aae", ".#aaaa", "..####" },
		big = { "....####", "....####", "....####", "....rrrr", "..######", "...#haaa", "...#weaa", "...#eeab", "...#aabb", "...#aaaa", "n..#rrrr", ".nn#hrra", ".n#haaae", "..#aaaaa", "..#saaae", "...#####" },
	},
	{ -- Infernox
		mid = { "w.....", "ww....", ".ww###", "..#aaa", ".#haaa", "a#a#aa", "##ayea", ".#aaaa", ".#saab", "..#bb#", "..#bby", "...###" },
		big = { "w.......", "ww......", "www.....", ".www####", "..w#haaa", "...#aaaa", "aa#a##aa", ".a#aay#a", "..#aayya", "..#aaaaa", "...#abbb", "r..#bb#b", "rr.#bbbb", "ry.#dyyd", "rr..#byy", "..r..###" },
	},
	{ -- Wickle
		mid = { ".....r", "....rb", "...rby", "...rby", ".....#", "...###", "..#haa", "..#aea", "..#aaa", "..#a##", "#.#saa", ".#####" },
		big = { ".......r", "......rb", ".....rby", "....rbyy", "....rbyw", ".....rby", ".......#", "...#####", "..#hhaaa", "..#haaaa", "..#aweaa", "..#aeeaa", "..#haaa#", "#.#aaabb", "##.#saaa", ".#######" },
	},
	{ -- Ghostick
		mid = { "...###", "..#haa", ".#haaa", ".#aeea", ".#aeea", "##abaa", "#aaa##", "##aabb", ".#aaaa", ".#aasa", "#ss#sa", "##.#.#" },
		big = { "....####", "...#haaa", "..#haaaa", ".#haaaaa", ".#haweea", ".#aaweea", ".#aaeeea", "##bbaaaa", "#aaaaaa#", "#aaaaarr", "###aaarr", "..#aaaar", "..#aaaaa", ".#asaasa", "#ss#ss#s", "##..#..#" },
	},
	{ -- Dicey
		mid = { ".#####", "#haaaa", "#abbaa", "#abbaa", "#aaaaa", "#aaeaa", "#aaeaa", "#aaaa#", "#abbaa", "#sbbss", ".#####", "..##.." },
		big = { "..######", ".#hhhhhh", "#haaaaaa", "#abbbaaa", "#abbbaab", "#abbbaab", "#aaaaaaa", "#aaaweaa", "#aaaeeaa", "#aaaaaa#", "#abbbaaa", "#abbbaaa", "#sbbbsss", ".#######", "..#aa#..", ".##aa#.." },
	},
	{ -- Boomblip
		mid = { ".....y", "....ry", ".....n", "....##", "..##aa", ".#haaa", "#hwwaa", "#awraa", "#aaaaa", "#aaaww", "#ssaa#", ".#####" },
		big = { "......ry", ".....ryy", "......ry", ".......n", "......nn", ".....#kk", "...###kk", "..#hhaaa", ".#hhaaaa", "#haa#aaa", "#haww#aa", "#aawraaa", "#aaaaaaa", "#saawwww", ".#ssaaaa", "..######" },
	},
	{ -- Crocobyte
		mid = { ".##...", "#we#..", "#wea##", "#aaaaa", "#haaaa", "#aaa#a", "#aaaaa", "#w#w#w", "#rrrrr", "#w#w#w", "#sbbbb", ".#####" },
		big = { "..###...", ".#wwe#..", ".#wee###", ".#aaaaaa", "#haaaaaa", "#haaaa#a", "#aaaaaaa", "#aaaaaaa", "#w#w#w#w", "##r#r#r#", "#rrrrrrr", "#w#w#w#w", "#abbbbbb", ".#sbdbdb", "#a##bbbb", "##.#####" },
	},
	{ -- Toxibat
		mid = { "...#..", "#..a#.", "a#.aa#", "aa#aaa", "aaahaa", "aaabea", "aabaaa", "#ab#ww", "#a##aa", ".#.#ba", "....#a", ".....#" },
		big = { "....#...", "#...a#..", "a#..ab#.", "aa#.aab#", "aaa#haaa", "abaaaaaa", "abaabbea", "aabaabba", "aabaaaaa", "#aba#www", "#aab#w#r", ".#ab##aa", ".#a#.#bb", "..#..#ba", "......#a", ".......#" },
	},
	{ -- Staticky
		mid = { "#.....", ".#....", "..#...", "######", "#a####", "#a#bbb", "#a#beb", "#a#bbb", "#a#bb#", "#s####", "######", ".##..." },
		big = { "k#......", ".k#.....", "..k#....", "...k#...", "########", "#haaaaaa", "#a######", "#a#bbbbw", "#a#bwebb", "#a#beebb", "#a#rrbbb", "#a#bbb##", "#a######", "#yasasas", "########", ".##k#..." },
	},
	{ -- Twinklet
		mid = { ".....#", "....#h", "....#a", "...#ha", "####aa", "#haaaa", ".#aaea", "..#aea", "..#baa", ".#aaa#", ".#s##.", ".##..." },
		big = { ".......#", "......#h", "......#h", ".....#ha", ".....#aa", "######aa", "#hhaaaaa", "#shaaaaa", ".#saweaa", "..#aeeaa", "..#bbaaa", ".#aaaa##", ".#aaaaas", "#saas###", "#ss##...", "##......" },
	},
	{ -- Balloony
		mid = { "...###", "..#abb", ".#aabb", "#haabb", "#haebb", "#aaebb", "#aaabb", ".#aab#", "..#abb", "...#..", "...#nn", "....nn" },
		big = { "....####", "..##abbb", ".#haabbb", "#haaabbb", "#haaabbb", "#hawebbb", "#aaeebbb", "#aaaabbb", "#saaabb#", ".#saabbb", "..#sabbb", "...#####", "....#..n", "....#..#", "....nnnn", "....nynn" },
	},
	{ -- Unibit
		mid = { ".....y", ".....y", "#...#y", "a#.#bb", "#a#bba", "#haaba", "#aaaaa", ".#eaaa", ".#aaaa", "..#aaa", "..#bb#", "...###" },
		big = { ".......y", ".......y", "#.....#y", "a#....#y", "ab#.##bb", "#a##bbbm", "#haabbrm", "#haaabba", ".#aaaaba", ".#aweaaa", ".#aeeaaa", ".#raaaaa", "..#aaaaa", "..#abb#b", "..#sbbbb", "...#####" },
	},
	{ -- Astrobit
		mid = { "...###", "..#haa", ".#a###", "#a#bbb", "#a#wbb", "#a#bbb", ".#a###", "#.#aaa", "a##ara", "#a#aaa", ".##saa", "..##.#" },
		big = { "....####", "..##haaa", ".#ha####", "#ha#bbbb", "#a#bwbbb", "#a#bwwbb", "#a#bbbbb", "#sa#dddd", ".#sa####", "..##aaaa", ".#a#raay", "#aa#aaam", "#ss#ssss", ".##aa###", "..#ss#..", "..###..." },
	},
	{ -- Singulo
		mid = { "...aaa", "..aa##", ".aa###", ".a####", "ha#w##", "ba#w##", "bbbbbb", "dbbbbb", ".a####", ".aa###", "..aa##", "...saa" },
		big = { "h...####", "..##asss", ".#as####", ".#s#####", "#as#####", "#s##ww##", "#s##ww##", "#s##ww##", "bbs#####", "bbbbbbbb", ".dbbbbbb", "#ssddddd", "#as#####", ".#as####", "..##asss", "h...####" },
	},
	{ -- Cthulbyte
		mid = { "...###", ".##haa", "#haaaa", "#haaaa", "#aaaaa", "#abeaa", "#aabaa", "#aaaaa", "a#a#a#", "#a#a#a", "a#.a#.", "#..#.." },
		big = { "....####", "..##hhaa", ".#hhaaaa", "#hhasaaa", "#haaaasa", "#haaaaaa", "#abbaaaa", "#abwebaa", "#aabeeba", "#aaabbaa", ".#aaaaaa", "#a#aa#aa", "#aa#ab#a", ".#a#.#ab", "#b#.#a#.", ".#..##.." },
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
	{ "rr..mm", "..##..", ".yyyy.", "yyyyyy" }, -- propeller cap
	{ "..r.", ".rrr", "..r.", "yyyy" }, -- feather headband
} :: { { string } }
Forms.BigHats = {
	{ "w........w", "wwkkkkkkww", ".wkkyykkw." }, -- viking helmet
	{ ".yyyyyy.", "y......y", ".yyyyyy.", "........" }, -- halo
	{ "....mm....", "...mmmm...", "...mymm...", "..mmmmmm..", "mmmmmmmmmm" }, -- wizard hat
	{ ".rr.", "rrrr", "ryyr", "ryyr" }, -- mohawk
	{ "..r.....", "..rr.r..", ".ryyrrr.", ".ryyyyr." }, -- flame
	{ "...nnnnnn...", "...nnnnnn...", "...rrrrrr...", "nnnnnnnnnnnn" }, -- cowboy hat
	{ "....####....", "..########..", ".####ww####.", "yyyyyyyyyyyy" }, -- pirate hat
	{ ".wwww.", "wwwwww", "wwwwww", ".wwww.", ".kkkk." }, -- chef hat
} :: { { string } }
Forms.Crowns = {
	{ "y...yy...y", "yy.yyyy.yy", "yyyyyyyyyy", "yyryymyyry" }, -- royal crown
	{ "y..........y", "yy........yy", ".yy..rr..yy.", ".yyyyrryyyy.", "..yyyyyyyy.." }, -- golden horns
	{ "....mm....", "...mwmm...", "y..mmmm..y", "yy.ymmy.yy", ".yyyyyyyy." }, -- crystal crest
	{ "....yy....", "y..yyyy..y", ".y.yyyy.y.", "..yyrryy..", "yyyyyyyyyy" }, -- sunburst
} :: { { string } }

-- Left wing; the right one is mirrored.
Forms.Wings = {
	{ "ww.....", "www....", "wwwww..", ".wwwwww", "..wwwww", "wwwwwww", ".wwwwww", "...wwww", "....ww." }, -- feather
	{ "#......", "b#.....", "bb##...", "bbbb##.", "bbbbbb#", "b#bb#bb", "#..b#.b", "...#..#" }, -- bat
	{ "....m..", "m...mm.", "mm..mmm", ".mm.mmm", "..mmmmm", "mmmmmmm", ".mmmm.m", "..m...." }, -- crystal
	{ "rrr....", "ryyrr..", "ryyyyr.", "rryyyyr", ".rrrrrr", "..rmmrr", ".rmmmr.", ".rrmr..", "..rr..." }, -- butterfly
} :: { { string } }

return Forms
