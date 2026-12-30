extends Panel

@onready var balance_label: Label = $WalletPanel/BalanceLabel

var _wallet_manager: Node
var _idle := Timer.new()


func _ready() -> void:
	z_index = 10
	_idle.one_shot = true
	_idle.wait_time = 5.0
	add_child(_idle)
	if not _idle.timeout.is_connected(_collapse):
		_idle.timeout.connect(_collapse)
	_wallet_manager = get_node_or_null("/root/WalletManager")
	if _wallet_manager == null:
		push_warning("WalletHUD cannot find WalletManager Autoload.")
		balance_label.text = "-- đ"
		return

	if not _wallet_manager.has_signal("balance_changed"):
		push_warning("WalletManager is missing balance_changed signal.")
	else:
		var callback: Callable = _on_balance_changed
		if not _wallet_manager.is_connected("balance_changed", callback):
			_wallet_manager.connect("balance_changed", callback)
	if not WalletManager.insufficient_funds.is_connected(_reveal):
		WalletManager.insufficient_funds.connect(_reveal)
	_update_balance()
	_reveal()


func _reveal() -> void:
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	modulate.a = 1.0
	_idle.start()


func _collapse() -> void:
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	modulate.a = 0.0


func _update_balance() -> void:
	if _wallet_manager == null:
		return
	balance_label.text = str(
		_wallet_manager.call(
			"format_vnd",
			int(_wallet_manager.call("get_balance"))
		)
	)
	balance_label.tooltip_text = balance_label.text


func _on_balance_changed(_new_balance: int) -> void:
	_update_balance()
	_reveal()
