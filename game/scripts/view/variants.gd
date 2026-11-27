class_name Variants
extends RefCounted


static func is_threshold(value: String) -> bool:
	return value.length() > 1 and value.begins_with("p") and value.substr(1).is_valid_int()


static func pick(variants: Array, selectors: Dictionary, random: RandomNumberGenerator) -> Dictionary:
	var matches: Array = []
	var threshold_keys: Dictionary = {}
	for variant: Dictionary in variants:
		var when: Dictionary = variant.get("when", {})
		var ok := true
		for key: String in when:
			var wanted := str(when[key])
			if is_threshold(wanted):
				threshold_keys[key] = true
				continue
			if selectors.has(key) and str(selectors[key]) != wanted:
				ok = false
				break
		if ok:
			matches.append(variant)
	for key: String in threshold_keys:
		var value := float(selectors.get(key, 100.0))
		var best := -1
		var lowest := 1 << 30
		for variant: Dictionary in matches:
			var when: Dictionary = variant.get("when", {})
			if not when.has(key) or not is_threshold(str(when[key])):
				continue
			var threshold := int(str(when[key]).substr(1))
			lowest = mini(lowest, threshold)
			if threshold <= value and threshold > best:
				best = threshold
		if best < 0:
			best = lowest
		matches = matches.filter(func(variant: Dictionary) -> bool:
			var when: Dictionary = variant.get("when", {})
			return not when.has(key) or int(str(when[key]).substr(1)) == best)
	if matches.is_empty():
		return variants[0] if not variants.is_empty() else {}
	return matches[random.randi() % matches.size()]


static func choose_variation(variants: Array, selectors: Dictionary, random: RandomNumberGenerator) -> void:
	if selectors.has("Variation"):
		return
	var values: Array = []
	for variant: Dictionary in variants:
		var value: Variant = variant.get("when", {}).get("Variation")
		if value != null and not values.has(value):
			values.append(value)
	if not values.is_empty():
		selectors["Variation"] = values[random.randi() % values.size()]


static func selectors_for(overrides: Dictionary) -> Dictionary:
	var selectors := GameConfig.DEFAULT_SELECTORS.merged(overrides, true)
	if not selectors.has("Culture"):
		var culture := AssetCache.culture_of(str(selectors.get("Civ", "")))
		if culture != "":
			selectors["Culture"] = culture
	return selectors
