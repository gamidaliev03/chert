extends RefCounted

## Survey in metres relative to each town's original population marker.
## Field order is x, z, width along X, depth along Z, storeys, frontage
## (+Z, +X, -Z, -X), optional lettering and architectural feature.
## Keep the diagonal pedestrian routes, vehicle paths and interactive lots open.
const TOWNS := ["yar", "plyos", "tumannyi_log", "bereg"]
const Venues := preload("res://world/venue_anchors.gd")
const Night := preload("res://world/kunis_night.gd")
const Trade := preload("res://world/trade_pavilions.gd")
const CENTER := {
	"yar": [
		[-14.8, -30.2, 16.6, 9.8, 3, 0, "РЫБНЫЕ РЯДЫ", "fish"],
		[-30, -30.2, 10.5, 9.4, 4, 0, "ЛЁД"],
		[-19.6, -1.75, 12.8, 9.7, 3, 1, "ЧАЙНАЯ"],
		[-33.4, -10, 10.1, 16.4, 4, 1, "СНАСТИ"],
		[-36, 6.9, 14.6, 11.1, 3, 1, "ПРЯНИКИ"],
		[-51, -10.5, 17.4, 13.5, 3, 0],
		[-69, -10.1, 14.6, 12.8, 4, 0],
		[-74, 4.66, 12, 12.3, 3, 0, "ШВЕЙНАЯ"],
		[19.74, 0.49, 7.04, 5.6, 3, 3, "СДОБА"],
		[34.18, -7.42, 10.62, 9.85, 3, 0, "РЫНОК"],
		[50.2, -8.4, 17.6, 12.6, 4, 0],
		[49.3, 4.12, 15.3, 7, 3, 0, "КВАС"],
		[-14.9, 23.61, 8.4, 5.36, 3, 2, "ГАЗЕТЫ"],
		[-32.9, 23.38, 6.2, 5, 3, 2],
		[14.7, 22.52, 13, 7.09, 3, 2, "БАКАЛЕЯ"],
		[29.4, 23.79, 10.7, 5.49, 4, 2],
	],
	"plyos": [
		[-17.4, -29.95, 15.2, 10.36, 3, 0, "СНЕЖНЫЙ ПЛЁС", "clock"],
		[-30.8, -29.65, 8.47, 9.7, 3, 0, "ПРОКАТ"],
		[-20.7, -2.2, 12.2, 9.6, 4, 1, "ПЕКАРНЯ"],
		[-34.4, -10.6, 12.6, 15.7, 3, 1, "ТУРБАЗА"],
		[-35.4, 2.7, 13.5, 7.75, 3, 0, "БУЛОЧНАЯ"],
		[-50.3, -11, 14, 15.8, 4, 0],
		[-52.7, 2.4, 14.6, 8.8, 4, 0, "ФОТО"],
		[-69.6, -11, 19.6, 15.8, 3, 0],
		[-71.7, 2.4, 18.1, 8.8, 3, 0],
		[20.55, 1.6, 9.48, 5.22, 2, 3, "КАФЕ"],
		[35, 3.7, 13.5, 8.55, 3, 3, "СУВЕНИРЫ"],
		[53.75, -15.1, 15, 4.78, 3, 0],
		[77, -15.2, 17.8, 4.9, 3, 0],
		[77, 5.2, 18.9, 11.95, 4, 0, "ВЕРШИНА"],
		[19.8, -29.15, 14.42, 9.9, 4, 0],
		[32.8, -29.65, 7.4, 8.7, 3, 0, "ЛЫЖИ"],
		[-18.87, 22.96, 12.04, 6.76, 3, 2, "СЫРЫ"],
		[-32.7, 23.68, 7.5, 5.49, 3, 2],
		[14.54, 21.36, 13.9, 9.43, 3, 2, "ПЛОМБИР"],
		[30.2, 23.66, 10.25, 5.56, 4, 2],
	],
	"tumannyi_log": [
		[-16.5, -29.9, 18.7, 10.3, 3, 0, "РЫНОК ДЕТАЛЕЙ", "works"],
		[-31.5, -30, 8.9, 9.5, 4, 0, "ВЕСЫ"],
		[-24.65, 1.89, 7.84, 4.31, 3, 1, "САПОЖНИК"],
		[-36.45, 1.09, 13.5, 8.33, 3, 0, "ПОСУДА"],
		[-49.74, 1.12, 9.6, 8.5, 4, 0, "МАСТЕРСКАЯ"],
		[-41.35, -18.02, 20, 3.98, 3, 0],
		[-65, -18.3, 18.8, 4.1, 3, 0],
		[20.33, 1.13, 9.1, 5.51, 3, 3, "СТОЛОВАЯ"],
		[33.84, -6.95, 10.06, 12.55, 3, 0, "ЭЛЕКТРИК"],
		[34.8, 6.24, 13.2, 7.8, 3, 3, "ДЕПО"],
		[48.71, -8.6, 15.5, 12.84, 4, 3],
		[52.5, 6.6, 13.25, 13, 3, 0, "СНАБЖЕНИЕ"],
		[69.8, -8, 19.48, 14.2, 3, 0],
		[74, 7.54, 18.65, 11.1, 3, 0],
		[17.03, -29.48, 17.66, 10.82, 3, 0],
		[32.9, -29.42, 8.54, 9.48, 4, 0],
		[-17.8, 22.98, 13.4, 6.83, 4, 2, "БУФЕТ"],
		[-31.8, 23.5, 8.9, 5.72, 3, 2],
		[14.23, 21, 12.41, 10.22, 3, 2, "КОФЕ"],
		[29, 23.4, 11.95, 5.71, 4, 2],
	],
	"bereg": [
		[-16.85, -30.19, 17.3, 9.58, 3, 0, "МОРСКОЙ КЛУБ", "beacon"],
		[20.45, 1.31, 9.08, 5.94, 4, 3, "МОРОЖЕНОЕ"],
		[34.42, -8.18, 11.6, 13.85, 4, 0, "МОРСКАЯ"],
		[34.68, 5.58, 14.2, 7.6, 3, 3, "ЛИМОНАД"],
		[50.7, -8.35, 15.82, 14.57, 5, 0],
		[52.45, 7.54, 12.86, 11.08, 4, 0, "АТЕЛЬЕ"],
		[71.8, -9.12, 19.95, 12.33, 4, 0, "ПОРТОВАЯ"],
		[-74.36, -8.6, 14.75, 14.65, 4, 0],
		[-74.3, 7.42, 14.77, 11.2, 4, 0, "КОНДИТЕРСКАЯ"],
		[32, -30.02, 7.25, 9.43, 5, 0],
		[197.03, 48, 12.1, 15, 4, 3, "КИНОПАНОРАМА", "cinema"],
		[114.68, 9.4, 14, 10.5, 5, 0],
		[132.95, 12, 19, 17, 4, 0],
		[155.36, 13.65, 21.1, 15, 6, 0],
		[176.82, 12.1, 15.9, 16.6, 5, 0],
		[106.72, 75.3, 15.82, 18, 4, 2],
		[123.6, 75.5, 12, 17.86, 5, 2],
		[146.57, 76.1, 13.53, 18, 5, 2],
		[174.4, 77.3, 15.91, 16, 4, 2],
	],
}

# Infill between the old address rows. The higher blocks are across the
# street from the gardens, leaving existing cottages and entrances intact.
const NORTH := [[9,24.8], [27.1,39.1], [42,61.1], [65.1,77], [79.6,93]]
const SOUTH := [[9.2,21.7], [24.7,41.4], [44.1,58.1], [61.6,75], [77,92.9]]
const VERGES := [[-81,18],[-61,16],[-39,18],[-8,17],[8.45,10.42],[32,17],[54,19],[77,16],[95,16]]


static func parcels(town: String) -> Array:
	var plots: Array = CENTER[town].duplicate()
	var style := TOWNS.find(town)
	for hand: int in [-1,1]:
		for row: Vector2 in [Vector2(-58.95,6.98), Vector2(-87.15,6.84), Vector2(52.75,9.59), Vector2(85,9.67)]:
			var spans := SOUTH if row.x > 0 else NORTH
			if town == "yar" and hand < 0 and row.x == 52.75:
				# Maintain the path to Galina's cabin at the edge of the woods.
				spans = [[11,28],[30,47],[82,93]]
			if town == "bereg" and hand > 0 and row.x == 52.75:
				row = Vector2(56.2,4.12)
			for interval: Array in spans:
				var x := hand * (float(interval[0]) + float(interval[1])) * .5
				if town == "yar" and x < -72 and row.x > 72:
					continue
				var floors := 3 + posmod(roundi(x+row.x*.62)+style,3)
				if absf(x) < 32 and style in [0,3]:
					floors += 1
				plots.append([x, row.x, interval[1]-interval[0], row.y, floors, 2 if row.x > 0 else 0])
		for block: Array in VERGES:
			var z := float(block[0])
			if town == "yar" and (hand > 0 or z >= 54):
				continue
			if town == "plyos" and ((hand < 0 and z > -39) or (hand > 0 and z == -8)):
				continue
			if town == "tumannyi_log" and hand < 0 and absf(z) < 10:
				continue
			if town == "bereg" and hand > 0 and z > 0:
				continue
			plots.append([hand * 106.55, z, 13.8, block[1], 4 if z < 0 else 3, 3 if hand > 0 else 1])
	_old_street(plots,town)
	_colonnades(plots,town)
	return plots


static func _old_street(plots: Array, town: String) -> void:
	# Retain the ground floors, entrances, benches and original name boards.
	# Size each upper storey to enclose the existing pitched roof, down to
	# the metal flashing of RegionProps._cabin.
	plots.append([15.1,-18.22,6.52,8.68,3,0,"","corner"])
	if town!="yar":
		plots.append([-14.8,-18.35,10.49,8.08,2,0,"","municipal"])
	if town=="bereg":
		for record: Array in [
			[22.,-27.4,10.46,8.718,5,0,"ОТЕЛЬ","hotel"],
			[17.8,19.5,10.46,8.718,3,0,"ЗВУК И СВЕТ","studio"],
			[-21.5,16.7,10.46,8.718,3,0,"КЛУБ","studio"],
			[35.,18.6,10.46,8.718,3,0,"","studio"]
		]:
			plots.append(record)


static func _colonnades(plots: Array, town: String) -> void:
	# The shop interiors load separately on approach. Their arcade is a
	# permanent part of the street, supported at its corners. The two
	# tight corners near the town hall and the shop in Kunis stay untouched.
	for bank in 2:
		for i in Venues.STREET_LOTS.size():
			var x: float = Venues.STREET_LOTS[i]
			if town == "bereg" and ((bank == 0 and i == 2) or (bank == 1 and i == 3)):
				continue
			if town == "yar" and bank == 1 and i == 0:
				x = 84.4
			plots.append([x, -29.96 if bank == 0 else 24.06, 7.34, 6.02, 2 + (i+bank)%3, bank*2, "", "arcade"])
	if Trade.ADDRESSES.has(town):
		var at: Vector2 = Trade.ADDRESSES[town].offset
		plots.append([at.x, at.y, 7.32, 6.14, 3 if town != "plyos" else 2, 0, "", "kiosk"])
	if town != "bereg":
		return
	for i in Night.LOTS:
		var north := i < Night.LOTS_IN_ROW
		var x := Night.START.x + Night.LOT_PITCH * (i % Night.LOTS_IN_ROW)
		var z := Night.START.y + (-1 if north else 1) * (Night.LANE_HALF + 2.86)
		plots.append([x, z, 7.63, 6.04, 3 + posmod(i*7 + i/3,3), 0 if north else 2, "", "casino" if i==8 else "night"])


static func streets(id: String) -> Array:
	# Leave through traffic to the regional transport graph. These are
	# residential lanes with aprons on both sides of the parallel streets.
	var runs := []
	for z: float in [-94.05,-66.25,-37.65,44.4,76.4,108.25]:
		var start := -96.1 if not (id=="plyos" and z>27.) else -102.
		var end := 96.1
		if id=="yar" and z==-37.65:
			end = -.36
		if id=="bereg" and z==44.4:
			end = -.34
		runs.append([Vector2(start,z),Vector2(end,z),4.66])
	for side: float in [-96.1,96.1]:
		var split := (id=="yar" and side>0) or (id=="plyos" and side<0)
		if split:
			runs.append([Vector2(side,-94.05),Vector2(side,-21.7),4.51])
			runs.append([Vector2(side,17.8),Vector2(side,108.25),4.51])
		else:
			runs.append([Vector2(side,-94.05),Vector2(side,108.25),4.51])
	if id=="bereg":
		runs.append([Vector2(96.1,0),Vector2(203.,0),5.1])
		runs.append([Vector2(96.1,90.28),Vector2(199.,90.28),5.1])
	return runs
