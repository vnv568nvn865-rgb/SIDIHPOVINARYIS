extends RefCounted
class_name StageCatalog

const STAGES := [
	{"name": "الغابة الأولى", "biome": "غابة خضراء", "group": "mixed", "description": "تعلم الحركة والقفز والتفاعل داخل الغابة."},
	{"name": "أطلال الغابة", "biome": "غابة قديمة", "group": "mixed", "description": "مسارات ملتفة وعقبات طبيعية جديدة."},
	{"name": "قلب الغابة", "biome": "غابة سحرية", "group": "mixed", "description": "تحديات مختلطة تقود إلى المراحل المتخصصة."},
	{"name": "الكثبان الذهبية", "biome": "الصحراء", "group": "biome", "description": "رمال وصخور ومسارات تتغير مع الكثبان."},
	{"name": "فوهة اللهب", "biome": "النار", "group": "biome", "description": "حرارة وشرر وممرات آمنة محدودة."},
	{"name": "الينابيع العميقة", "biome": "المياه العذبة", "group": "biome", "description": "ممرات مائية وتحديات تحت سطح الماء."},
	{"name": "مملكة المحيط", "biome": "البحر", "group": "biome", "description": "شعاب وصخور بحرية وكائنات مائية."},
	{"name": "قمم الصقيع", "biome": "الجليد", "group": "biome", "description": "أرض زلقة وحواجز جليدية."},
	{"name": "الغابة الممطرة", "biome": "الغابة الاستوائية", "group": "biome", "description": "نباتات كثيفة ومطر وعقبات طبيعية."},
	{"name": "الكهوف البلورية", "biome": "الكريستال", "group": "biome", "description": "بلورات مضيئة وممرات صخرية."},
	{"name": "المدار الصناعي", "biome": "خيال علمي", "group": "scifi", "description": "منشأة مستقبلية وأبواب طاقة."},
	{"name": "المختبر النجمي", "biome": "خيال علمي", "group": "scifi", "description": "منصات متحركة وممرات ضوئية."},
	{"name": "الممر السري", "biome": "مرحلة خاصة", "group": "special", "description": "تحدٍ إضافي للمستكشفين."},
	{"name": "حديقة المرايا", "biome": "مرحلة خاصة", "group": "special", "description": "مسارات خادعة وتحديات مركبة."},
	{"name": "قمة الأبطال", "biome": "مرحلة خاصة", "group": "special", "description": "الاختبار الأخير."}
]

static func get_stage(level_number: int) -> Dictionary:
	if level_number < 1 or level_number > STAGES.size():
		return {}
	return STAGES[level_number - 1]

static func get_stage_name(level_number: int) -> String:
	var stage := get_stage(level_number)
	return str(stage.get("name", "مرحلة غير معروفة"))

static func is_special(level_number: int) -> bool:
	var stage := get_stage(level_number)
	return str(stage.get("group", "")) == "special"
