class_name MissionStarts
extends RefCounted
## FICHIER GÉNÉRÉ par tools/gen_mission_starts.gd : ne pas éditer à la main.
## Point de départ de chaque mission (là où le joueur apparaît) : sert de point de rendez-vous après la mission précédente.

const POS := {
	"m01": Vector3(1399.26, 1.02, 1462.43),
	"m02": Vector3(1399.26, 1.02, 1462.43),
	"m03": Vector3(1399.26, 1.02, 1462.43),
	"m04": Vector3(1399.26, 1.02, 1462.43),
	"m05": Vector3(1399.26, 1.02, 1462.43),
	"m06": Vector3(1399.26, 1.02, 1462.43),
	"m07": Vector3(1399.26, 1.02, 1462.43),
	"m08": Vector3(1238.02, 14.28, 2157.95),
	"m09": Vector3(1470.01, -20.76, 1279.99),
	"m10": Vector3(1454.00, -18.40, 1293.00),
	"m11": Vector3(1327.31, 14.69, 2148.88),
	"m12": Vector3(1449.65, 1.66, 1439.47),
	"m13": Vector3(1419.61, -0.24, 1389.37),
	"m14": Vector3(1501.82, -23.93, 1390.57),
	"m15": Vector3(1458.47, -3.02, 1391.40),
	"m16": Vector3(1448.47, -0.01, 1413.40),
	"m17": Vector3(1644.00, 16.15, 2208.30),
	"m18": Vector3(1147.37, 5.36, 1607.35),
	"m19": Vector3(1449.65, 1.19, 1427.47),
	"m20": Vector3(1149.37, 5.37, 1607.35),
	"m21": Vector3(1644.00, 16.15, 2208.30),
	"m22": Vector3(1483.65, -0.08, 1447.47),
	"m23": Vector3(1387.15, -5.37, 1229.46),
	"m24": Vector3(1549.00, -32.57, 1360.00),
	"m25": Vector3(1848.26, -23.88, 1578.43),
	"m26": Vector3(1254.11, 14.70, 2154.78),
	"m27": Vector3(1517.82, -24.77, 1384.57),
	"m28": Vector3(1517.82, -24.77, 1384.57),
	"m29": Vector3(1080.15, 9.59, 1788.75),
	"m30": Vector3(1476.00, -19.15, 1300.00),
}


static func of(key: String) -> Vector3:
	return POS.get(key, Vector3.ZERO)


static func has(key: String) -> bool:
	return POS.has(key)
