class_name ShopLightTable
## 시각별 빛의 양 (상점 화면·빛 명세서 3장). 숫자만 다루고 화면은 모른다.

const DAY_MINUTES := 24 * 60
const LAMP_NIGHT := 0.15   ## 밤 어둠이 이보다 크면 등불을 켠다

## [시각(분), 햇빛, 노을빛, 밤 어둠, 창밖]
const ROWS := [
	[0, 0.0, 0.0, 1.0, "dawn"],
	[4 * 60 + 30, 0.0, 0.0, 1.0, "dawn"],
	[5 * 60 + 30, 0.0, 0.4, 0.6, "sunset"],
	[7 * 60, 0.4, 0.0, 0.0, "day"],
	[10 * 60, 0.8, 0.0, 0.0, "day"],
	[12 * 60, 1.0, 0.0, 0.0, "day"],
	[15 * 60, 1.0, 0.0, 0.0, "day"],
	[17 * 60, 0.6, 0.0, 0.0, "day"],
	[18 * 60 + 30, 0.0, 0.9, 0.25, "sunset"],
	[20 * 60, 0.0, 0.0, 1.0, "evening"],
	[23 * 60, 0.0, 0.0, 1.0, "evening"],
	[24 * 60, 0.0, 0.0, 1.0, "dawn"],
]


## 그 시각의 빛. 하루(1440분)를 넘는 값은 시각으로 바꿔 본다. 두 줄 사이는 비율대로 섞는다.
## outside 위에 outside_next를 mix만큼 덮는다.
static func sample(minute: float) -> Dictionary:
	var m := fposmod(minute, DAY_MINUTES)
	var i := 0
	while m >= ROWS[i + 1][0]:
		i += 1
	var a: Array = ROWS[i]
	var b: Array = ROWS[i + 1]
	var t := inverse_lerp(a[0], b[0], m)
	var night := lerpf(a[3], b[3], t)
	return {
		"sun": lerpf(a[1], b[1], t),
		"sunset": lerpf(a[2], b[2], t),
		"night": night,
		"outside": a[4],
		"outside_next": b[4],
		"mix": t,
		"lamp_on": night > LAMP_NIGHT,
	}
