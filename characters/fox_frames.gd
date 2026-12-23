extends RefCounted
# Generated with the sprite sheets: sheet rows, and where the tails grow in each frame.

const CELLS := [Vector2(364,306),Vector2(478,306)]
const FOOT := 283.3
const STORED := 0.8095
const FOX_ROWS := ["idle", "run", "pounce", "land", "claw", "claw2", "spin", "howl", "vanish", "ambush", "pant", "awaken"]
const WOMAN_ROWS := ["idle", "walk", "raise", "leap", "slam", "pant", "ring", "throw", "guard", "awaken", "defeat"]
const ROOTS := [
	{
		"idle":[Vector2(-80,-109),Vector2(-79,-110),Vector2(-78,-110),Vector2(-80,-110),Vector2(-80,-112),Vector2(-81,-112),Vector2(-82,-111),Vector2(-82,-111),Vector2(-82,-112),Vector2(-81,-114),Vector2(-80,-114),Vector2(-80,-112)],
		"run":[Vector2(-84,-111),Vector2(-87,-108),Vector2(-103,-102),Vector2(-106,-108),Vector2(-92,-125),Vector2(-79,-135),Vector2(-78,-134),Vector2(-81,-134),Vector2(-84,-134),Vector2(-86,-123),Vector2(-94,-106),Vector2(-96,-104)],
		"pounce":[Vector2(-86,-103),Vector2(-84,-108),Vector2(-84,-112),Vector2(-84,-117),Vector2(-84,-122),Vector2(-87,-107),Vector2(-100,-100),Vector2(-112,-135),Vector2(-107,-190),Vector2(-98,-210),Vector2(-98,-180),Vector2(-98,-134)],
		"land":[Vector2(-98,-120),Vector2(-92,-114),Vector2(-91,-97),Vector2(-98,-90),Vector2(-98,-107),Vector2(-90,-121),Vector2(-90,-121),Vector2(-94,-123),Vector2(-93,-130),Vector2(-89,-135),Vector2(-88,-135),Vector2(-90,-134)],
		"claw":[Vector2(-77,-96),Vector2(-69,-98),Vector2(-63,-96),Vector2(-68,-95),Vector2(-76,-94),Vector2(-83,-92),Vector2(-89,-93),Vector2(-96,-94),Vector2(-100,-88),Vector2(-92,-89),Vector2(-84,-102),Vector2(-82,-107)],
		"claw2":[Vector2(-94,-96),Vector2(-91,-103),Vector2(-88,-110),Vector2(-86,-118),Vector2(-88,-110),Vector2(-87,-96),Vector2(-82,-95),Vector2(-81,-98),Vector2(-84,-96),Vector2(-87,-100),Vector2(-88,-109),Vector2(-90,-115)],
		"spin":[Vector2(-94,-110),Vector2(-70,-106),Vector2(0,-134),Vector2(80,-107),Vector2(98,-121),Vector2(-34,-117),Vector2(0,-124),Vector2(-46,-111),Vector2(-84,-107),Vector2(-78,-114),Vector2(-86,-110),Vector2(-85,-104)],
		"howl":[Vector2(-76,-92),Vector2(-71,-86),Vector2(-65,-74),Vector2(-65,-71),Vector2(-68,-70),Vector2(-68,-66),Vector2(-68,-65),Vector2(-66,-66),Vector2(-64,-67),Vector2(-64,-66),Vector2(-68,-66),Vector2(-74,-77)],
		"vanish":[Vector2(-100,-109),Vector2(-97,-109),Vector2(-94,-117),Vector2(-102,-113),Vector2(-92,-128),Vector2(-90,-125),Vector2(-34,-149),Vector2(-71,-128),Vector2(-75,-127),Vector2(-68,-136),Vector2(-64,-136),Vector2(-66,-153)],
		"ambush":[Vector2(-73,-98),Vector2(-72,-98),Vector2(-81,-92),Vector2(-93,-97),Vector2(-92,-126),Vector2(-97,-130),Vector2(-109,-110),Vector2(-109,-111),Vector2(-98,-121),Vector2(-91,-118),Vector2(-89,-114),Vector2(-86,-116)],
		"pant":[Vector2(-95,-116),Vector2(-88,-114),Vector2(-86,-112),Vector2(-87,-115),Vector2(-89,-122),Vector2(-90,-128),Vector2(-90,-130),Vector2(-90,-128),Vector2(-92,-125),Vector2(-91,-124),Vector2(-92,-122),Vector2(-96,-119)],
		"awaken":[Vector2(-104,-104),Vector2(-89,-112),Vector2(-82,-99),Vector2(-66,-70),Vector2(-68,-80),Vector2(-91,-80),Vector2(-87,-107),Vector2(-86,-112),Vector2(-50,-106),Vector2(-44,-110),Vector2(-35,-118),Vector2(-32,-121)],
	},
	{
		"idle":[Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134),Vector2(-10,-134)],
		"walk":[Vector2(-14,-142),Vector2(-14,-141),Vector2(-14,-147),Vector2(-14,-153),Vector2(-14,-150),Vector2(-14,-145),Vector2(-14,-143),Vector2(-14,-145),Vector2(-14,-152),Vector2(-14,-152),Vector2(-14,-142),Vector2(-14,-140)],
		"raise":[Vector2(-19,-144),Vector2(-24,-145),Vector2(-22,-148),Vector2(-20,-150),Vector2(-18,-148),Vector2(-28,-148),Vector2(-36,-150),Vector2(-37,-152),Vector2(-37,-154),Vector2(-33,-149),Vector2(-18,-143),Vector2(5,-146)],
		"leap":[Vector2(-14,-154),Vector2(-14,-180),Vector2(-14,-186),Vector2(-14,-168),Vector2(-14,-162),Vector2(-14,-162),Vector2(-14,-160),Vector2(-14,-163),Vector2(-14,-172),Vector2(-14,-176),Vector2(-14,-176),Vector2(-14,-176)],
		"slam":[Vector2(-12,-145),Vector2(-30,-127),Vector2(-25,-111),Vector2(-22,-109),Vector2(-7,-112),Vector2(-2,-115),Vector2(-19,-118),Vector2(-22,-126),Vector2(-9,-140),Vector2(4,-144),Vector2(1,-136),Vector2(-12,-134)],
		"pant":[Vector2(27,-137),Vector2(26,-145),Vector2(26,-145),Vector2(29,-140),Vector2(30,-138),Vector2(29,-142),Vector2(26,-140),Vector2(26,-134),Vector2(26,-133),Vector2(22,-132),Vector2(20,-124),Vector2(23,-124)],
		"ring":[Vector2(-4,-151),Vector2(-6,-150),Vector2(-6,-152),Vector2(-20,-163),Vector2(6,-160),Vector2(-21,-167),Vector2(11,-156),Vector2(13,-146),Vector2(15,-147),Vector2(7,-152),Vector2(-4,-152),Vector2(-5,-152)],
		"throw":[Vector2(-2,-141),Vector2(0,-142),Vector2(-1,-146),Vector2(2,-149),Vector2(12,-150),Vector2(21,-149),Vector2(23,-148),Vector2(20,-149),Vector2(13,-150),Vector2(-6,-148),Vector2(-30,-144),Vector2(-36,-142)],
		"guard":[Vector2(-30,-159),Vector2(-32,-158),Vector2(-33,-158),Vector2(-25,-158),Vector2(-10,-157),Vector2(-4,-153),Vector2(-1,-148),Vector2(-1,-146),Vector2(-4,-150),Vector2(-12,-153),Vector2(-18,-152),Vector2(-10,-151)],
		"awaken":[Vector2(-14,-140),Vector2(-14,-140),Vector2(-14,-140),Vector2(-14,-158),Vector2(-14,-173),Vector2(-14,-167),Vector2(-14,-169),Vector2(-14,-154),Vector2(-66,-134),Vector2(-39,-140),Vector2(-39,-143),Vector2(-39,-152)],
		"defeat":[Vector2(-32,-151),Vector2(-31,-142),Vector2(-4,-132),Vector2(-2,-122),Vector2(-14,-112),Vector2(-14,-95),Vector2(-14,-74),Vector2(-14,-73),Vector2(-14,-93),Vector2(-14,-103),Vector2(-14,-103),Vector2(-14,-102)],
	},
]
