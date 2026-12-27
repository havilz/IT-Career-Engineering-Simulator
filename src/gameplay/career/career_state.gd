class_name CareerState
extends RefCounted

## Player economy & career progression state (money, XP, level, reputation).

const SCHEMA_VERSION: int = 1
const XP_PER_LEVEL: int = 250

signal career_changed

var money: int = 500
var xp: int = 0
var reputation: int = 0
var completed_job_ids: Array[String] = []


func get_level() -> int:
	return 1 + int(xp / XP_PER_LEVEL)


func has_completed_job(job_id: String) -> bool:
	return completed_job_ids.has(job_id)


func grant_job_reward(job_id: String, reward_money: int, reward_xp: int, reward_reputation: int) -> void:
	money += maxi(reward_money, 0)
	xp += maxi(reward_xp, 0)
	reputation += maxi(reward_reputation, 0)
	if job_id != "" and not completed_job_ids.has(job_id):
		completed_job_ids.append(job_id)
	career_changed.emit()


func reset_default() -> void:
	money = 500
	xp = 0
	reputation = 0
	completed_job_ids.clear()
	career_changed.emit()


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"money": money,
		"xp": xp,
		"reputation": reputation,
		"completed_job_ids": completed_job_ids.duplicate(),
	}


func from_dict(data: Dictionary) -> bool:
	money = int(data.get("money", 500))
	xp = int(data.get("xp", 0))
	reputation = int(data.get("reputation", 0))
	completed_job_ids.clear()
	var raw_ids: Variant = data.get("completed_job_ids", [])
	if raw_ids is Array:
		for item in raw_ids:
			completed_job_ids.append(str(item))
	career_changed.emit()
	return true
