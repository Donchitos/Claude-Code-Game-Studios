class_name RateMeter
extends RefCounted
## Counts events (or busy seconds) in one-second buckets over a sliding window.
## Used for Ist-Durchsatz (per minute) and Auslastung.

var window_s: int = 60
var _values: PackedFloat64Array
var _stamps: PackedInt64Array
var created_at: float = 0.0


func _init(window: float = 60.0, now: float = 0.0) -> void:
	window_s = maxi(1, int(window))
	_values.resize(window_s)
	_stamps.resize(window_s)
	_stamps.fill(-1)
	created_at = now


## Adds [param amount] at sim time [param now].
func add(now: float, amount: float) -> void:
	var sec := int(floor(now))
	var i := sec % window_s
	if _stamps[i] != sec:
		_stamps[i] = sec
		_values[i] = 0.0
	_values[i] += amount


## Sum over the window ending at [param now].
func total(now: float) -> float:
	var sec := int(floor(now))
	var s := 0.0
	for i in window_s:
		if _stamps[i] > sec - window_s and _stamps[i] <= sec:
			s += _values[i]
	return s


## Seconds of the window that have actually elapsed (avoids low readings at start).
func span(now: float) -> float:
	return clampf(now - created_at, 1.0, float(window_s))


## Events per minute.
func per_minute(now: float) -> float:
	return total(now) / span(now) * 60.0


## Fraction 0..1 (for busy seconds).
func fraction(now: float) -> float:
	return clampf(total(now) / span(now), 0.0, 1.0)
