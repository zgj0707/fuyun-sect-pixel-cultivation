extends Node

const APP_ID := "1165862"
const REWARDED_SPACE_ID := "1065044"
const ORIENTATION := "landscape"
const AD_DAILY_LIMITS := {"battle_double": 5, "free_five_dice": 2, "tribulation_boost": 3, "tower_reroll": 5, "tower_revive": 2, "supply_gift": 3, "full_heal": 3, "beauty_dual_reset": 2}

var mock_auto_reward: bool = true
var _is_showing: bool = false
var _last_show_ms: int = -9999
var _js_cb: Variant = null
var _pending_pid: String = ""
var _pending_reward_cb: Callable = Callable()
var _pending_fail_cb: Callable = Callable()

func show_rewarded(placement_id: String, on_reward: Callable, on_fail: Callable = Callable()) -> void:
	if not GameState.can_watch_ad(placement_id):
		if on_fail.is_valid():
			on_fail.call("今日该仙缘观影次数已用尽，明日再来")
		return
	if _is_showing or Time.get_ticks_msec() - _last_show_ms < 1500:
		if on_fail.is_valid():
			on_fail.call("仙缘幻境正在凝聚，请稍候再试")
		return
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("typeof window.__fuyunTapAd === 'object'")):
		_is_showing = true
		_last_show_ms = Time.get_ticks_msec()
		_pending_pid = placement_id
		_pending_reward_cb = on_reward
		_pending_fail_cb = on_fail
		_js_cb = JavaScriptBridge.create_callback(_on_web_ad_result)
		var win: Variant = JavaScriptBridge.get_interface("window")
		win.__fuyunTapAd.showRewarded(REWARDED_SPACE_ID, ORIENTATION, _js_cb)
	elif mock_auto_reward:
		_last_show_ms = Time.get_ticks_msec()
		GameState.record_ad_watch(placement_id)
		if on_reward.is_valid():
			on_reward.call()
	elif on_fail.is_valid():
		on_fail.call("仙缘幻境暂不可用，请稍后再试")

func _on_web_ad_result(args: Array) -> void:
	if not _is_showing:
		return
	_is_showing = false
	var res: Dictionary = {}
	if not args.is_empty():
		var raw: Variant = args[0]
		if raw is Dictionary:
			res = raw
		elif raw is String:
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary:
				res = parsed
	var pid: String = _pending_pid
	var reward_cb: Callable = _pending_reward_cb
	var fail_cb: Callable = _pending_fail_cb
	_pending_pid = ""
	_pending_reward_cb = Callable()
	_pending_fail_cb = Callable()
	if bool(res.get("ended", false)):
		GameState.record_ad_watch(pid)
		if reward_cb.is_valid():
			reward_cb.call()
	elif fail_cb.is_valid():
		fail_cb.call(str(res.get("msg", "未完整观看视频，未获得奖励")))
