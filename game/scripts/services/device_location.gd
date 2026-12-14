extends Node

signal changed(status: Status, caption: String)

enum Status { OFF, SEARCHING, FOUND, DENIED, DISABLED, NO_FIX, UNSUPPORTED }

const Regions := preload("res://scripts/services/device_regions.gd")
const COARSE := "android.permission.ACCESS_COARSE_LOCATION"
const REFRESH_SECONDS := 15.0
const MAX_AGE_SECONDS := 120
const WINDOWS_PROBE := """
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$watcher = $null
$reply = @{ state = 'no_fix' }
try {
    Add-Type -AssemblyName System.Device
    $watcher = [System.Device.Location.GeoCoordinateWatcher]::new()
    $watcher.Start($true)
    $deadline = [DateTimeOffset]::UtcNow.AddSeconds(7)
    do {
        if ($watcher.Permission -eq 'Denied') {
            $reply.state = 'denied'
            break
        }
        if ($watcher.Status -eq 'Disabled') {
            $reply.state = 'disabled'
            break
        }
        $position = $watcher.Position
        if (-not $position.Location.IsUnknown -and
            ([DateTimeOffset]::UtcNow - $position.Timestamp).TotalSeconds -le 120) {
            $reply = @{
                state = 'found'
                lat = [Math]::Round($position.Location.Latitude, 2)
                lon = [Math]::Round($position.Location.Longitude, 2)
                time = $position.Timestamp.ToUnixTimeSeconds()
            }
            break
        }
        Start-Sleep -Milliseconds 250
    } while ([DateTimeOffset]::UtcNow -lt $deadline)
} catch {
    $reply.state = 'unavailable'
} finally {
    if ($null -ne $watcher) { $watcher.Dispose() }
}
[Console]::WriteLine(($reply | ConvertTo-Json -Compress))
"""

var active := false
var _timer := Timer.new()
var _next_query := 0.0
var _process_id := -1
var _stdio: FileAccess
var _stderr: FileAccess
var _output := PackedByteArray()
var _manager: Object
var _listener: Object
var _android_provider := ""
var _android_waiting := false
var _last_fix := 0


func _ready() -> void:
	_timer.wait_time = 1.0
	_timer.timeout.connect(_poll)
	add_child(_timer)
	if OS.get_name() == "Android":
		get_tree().on_request_permissions_result.connect(_permission_result)


func start() -> void:
	if active:
		return
	active = true
	changed.emit(Status.SEARCHING, "正在定位…")
	match OS.get_name():
		"Windows":
			_start_windows_probe()
		"Android":
			_android_waiting = true
			if OS.request_permission(COARSE):
				_android_waiting = false
				_start_android_updates()
		_:
			_finish(Status.UNSUPPORTED, "当前平台暂无设备定位")
	if active:
		_timer.start()


func stop() -> void:
	_clear()
	changed.emit(Status.OFF, "定位未开启")


func _exit_tree() -> void:
	_clear()


func _clear() -> void:
	active = false
	_android_waiting = false
	_last_fix = 0
	_timer.stop()
	if _process_id != -1:
		if OS.is_process_running(_process_id):
			OS.kill(_process_id)
		_close_probe()
	if _manager and _listener:
		_manager.removeUpdates(_listener)
	_listener = null
	_manager = null
	_android_provider = ""


func _finish(status: Status, caption: String) -> void:
	_clear()
	changed.emit(status, caption)


func _poll() -> void:
	if OS.get_name() == "Windows":
		_poll_windows()
	elif _manager and _listener:
		var location: Object = _manager.getLastKnownLocation(_android_provider)
		if location:
			var timestamp := int(float(location.getTime()) / 1000.0)
			if timestamp > _last_fix:
				_publish_fix(float(location.getLatitude()), float(location.getLongitude()), timestamp)
	if _last_fix != 0 and int(Time.get_unix_time_from_system()) - _last_fix > MAX_AGE_SECONDS:
		_last_fix = 0
		if active:
			changed.emit(Status.NO_FIX, "正在等待新的位置")


func _start_windows_probe() -> void:
	var exe := OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	var encoded := Marshalls.raw_to_base64(WINDOWS_PROBE.to_utf16_buffer())
	var probe := OS.execute_with_pipe(exe, ["-NoLogo", "-NoProfile", "-NonInteractive",
		"-EncodedCommand", encoded], false)
	if probe.is_empty():
		_finish(Status.UNSUPPORTED, "系统定位组件不可用")
		return
	_process_id = probe.pid
	_stdio = probe.stdio
	_stderr = probe.stderr


func _poll_windows() -> void:
	if _process_id == -1:
		if Time.get_ticks_msec() >= _next_query:
			_start_windows_probe()
		return
	_output.append_array(_stdio.get_buffer(2048))
	_stderr.get_buffer(2048)
	if OS.is_process_running(_process_id):
		return
	_output.append_array(_stdio.get_buffer(2048))
	var reply: Variant = JSON.parse_string(_output.get_string_from_utf8().strip_edges())
	_close_probe()
	_next_query = Time.get_ticks_msec() + REFRESH_SECONDS * 1000
	if typeof(reply) != TYPE_DICTIONARY:
		_finish(Status.NO_FIX, "暂未获得位置")
		return
	match reply.get("state"):
		"found":
			_publish_fix(float(reply.lat), float(reply.lon), int(reply.time))
		"denied":
			_finish(Status.DENIED, "定位权限未开启")
		"disabled":
			_finish(Status.DISABLED, "系统定位已关闭")
		"unavailable":
			_finish(Status.UNSUPPORTED, "系统定位组件不可用")
		_:
			if _last_fix == 0:
				changed.emit(Status.NO_FIX, "暂未获得位置，正在重试")


func _close_probe() -> void:
	_process_id = -1
	_stdio = null
	_stderr = null
	_output.clear()


func _permission_result(permission: String, granted: bool) -> void:
	if not active or not _android_waiting or permission != COARSE:
		return
	_android_waiting = false
	if granted:
		_start_android_updates()
	else:
		_finish(Status.DENIED, "定位权限未开启")


func _start_android_updates() -> void:
	var runtime := Engine.get_singleton("AndroidRuntime")
	var wrapper := Engine.get_singleton("JavaClassWrapper")
	if not runtime or not wrapper:
		_finish(Status.UNSUPPORTED, "系统定位组件不可用")
		return
	_manager = runtime.getApplicationContext().getSystemService("location")
	if not _manager:
		_finish(Status.UNSUPPORTED, "系统定位组件不可用")
		return
	_android_provider = "network"
	if not _manager.isProviderEnabled(_android_provider):
		_android_provider = "fused"
		if not _manager.isProviderEnabled(_android_provider):
			_finish(Status.DISABLED, "系统定位已关闭或不可用")
			return
	_listener = wrapper.create_proxy(self, ["android.location.LocationListener"])
	var looper: Object = wrapper.wrap("android.os.Looper").getMainLooper()
	if not _listener or not looper:
		_finish(Status.UNSUPPORTED, "系统定位组件不可用")
		return
	_manager.requestLocationUpdates(_android_provider, 10000, 0.0, _listener, looper)


func onLocationChanged(_location: Variant) -> void:
	pass


func onProviderDisabled(_provider: String) -> void:
	if active:
		_finish.call_deferred(Status.DISABLED, "系统定位已关闭")


func onProviderEnabled(_provider: String) -> void:
	pass


func onStatusChanged(_provider: String, _status: int, _extras: Object) -> void:
	pass


func _publish_fix(lat: float, lon: float, timestamp: int) -> void:
	var age := int(Time.get_unix_time_from_system()) - timestamp
	var recent := age >= -5 and age <= MAX_AGE_SECONDS and timestamp >= _last_fix
	var valid := is_finite(lat) and is_finite(lon) and absf(lat) <= 90.0 and absf(lon) <= 180.0
	if not active or not recent or not valid:
		return
	_last_fix = timestamp
	var region := Regions.find(lat, lon)
	changed.emit(Status.FOUND, region if not region.is_empty() else "地区暂未识别")
