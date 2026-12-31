class_name Purse
extends RefCounted
## The market's money. Never less than nothing: what can't be paid isn't bought.

signal changed

const TO_BEGIN_WITH := 3000
## What the market gets of each sale. The rest is the stallholder's.
const SHARE_PERCENT := 30

var money: int


func _init(p_money := TO_BEGIN_WITH) -> void:
	money = p_money


func can_afford(cost: int) -> bool:
	return cost <= money


## Returns false, and takes nothing, if there isn't enough.
func pay(cost: int) -> bool:
	if not can_afford(cost):
		return false
	add(-cost)
	return true


func add(amount: int) -> void:
	if amount != 0:
		money += amount
		changed.emit()


## The market's part of one sale. Taken sale by sale, so that the small signs
## at the stalls add up to exactly what comes in.
static func share_of(price: int) -> int:
	@warning_ignore("integer_division")
	return price * SHARE_PERCENT / 100


## An amount as the player reads it, such as "¥1,250".
static func yen(amount: int) -> String:
	var digits := str(absi(amount))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return ("-" if amount < 0 else "") + "¥" + digits
