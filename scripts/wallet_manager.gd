extends Node

const MAX_BALANCE := 9007199254740991

signal balance_changed(new_balance: int)
signal insufficient_funds

var _balance: int = 0


func add_money(amount: int) -> void:
	if amount <= 0:
		push_warning("Số tiền phải lớn hơn 0.")
		return

	_balance += amount
	balance_changed.emit(_balance)
	print(
		"Money added: +",
		format_vnd(amount),
		" (balance: ",
		format_vnd(_balance),
		")"
	)


func spend_money(amount: int) -> bool:
	if amount <= 0:
		push_warning("Số tiền phải lớn hơn 0.")
		return false

	if not can_afford(amount):
		insufficient_funds.emit()
		return false

	_balance -= amount
	balance_changed.emit(_balance)
	print(
		"Money spent: -",
		format_vnd(amount),
		" (balance: ",
		format_vnd(_balance),
		")"
	)
	return true


func can_afford(amount: int) -> bool:
	return amount > 0 and _balance >= amount


func get_balance() -> int:
	return _balance


func restore_balance(saved_balance: Variant, notify: bool = true) -> bool:
	var balance_type: int = typeof(saved_balance)
	if balance_type != TYPE_INT and balance_type != TYPE_FLOAT:
		push_warning("Cannot restore wallet balance: value is not numeric.")
		return false

	var balance_number: float = float(saved_balance)
	if (
		not is_finite(balance_number)
		or balance_number != floorf(balance_number)
		or balance_number < 0.0
	):
		push_warning("Cannot restore wallet balance: value is invalid.")
		return false

	_balance = int(balance_number)
	if notify:
		balance_changed.emit(_balance)
	return true


func reset_wallet() -> void:
	if _balance == 0:
		return

	_balance = 0
	balance_changed.emit(_balance)
	print("Wallet reset: ", format_vnd(_balance))


func format_vnd(amount: int) -> String:
	var amount_text: String = str(amount)
	var sign: String = ""
	if amount_text.begins_with("-"):
		sign = "-"
		amount_text = amount_text.substr(1)

	var formatted: String = ""
	while amount_text.length() > 3:
		formatted = "." + amount_text.right(3) + formatted
		amount_text = amount_text.left(amount_text.length() - 3)

	return sign + amount_text + formatted + " đ"
