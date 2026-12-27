class_name DeviceDiagnosticsHud
extends CanvasLayer

## Read-only runtime diagnostics overlay for Phase 0 device & renderer validation.
## Presentation-only: contains no gameplay or simulation logic.

const UPDATE_INTERVAL_SEC: float = 0.25

@onready var _metrics_label: Label = %MetricsLabel

var _elapsed: float = 0.0
var _frame_count: int = 0
var _worst_frame_ms: float = 0.0


func _ready() -> void:
	_refresh_label(0.0, 0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	_frame_count += 1
	var frame_ms: float = delta * 1000.0
	if frame_ms > _worst_frame_ms:
		_worst_frame_ms = frame_ms

	if _elapsed >= UPDATE_INTERVAL_SEC:
		var avg_ms: float = (_elapsed / float(maxi(_frame_count, 1))) * 1000.0
		_refresh_label(avg_ms, _worst_frame_ms)
		_elapsed = 0.0
		_frame_count = 0
		_worst_frame_ms = 0.0


func _refresh_label(avg_frame_ms: float, max_frame_ms: float) -> void:
	if _metrics_label == null:
		return

	var fps: int = Engine.get_frames_per_second()
	var renderer: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"))
	var gpu_name: String = RenderingServer.get_video_adapter_name()
	var gpu_api: String = RenderingServer.get_video_adapter_api_version()
	var vp_size: Vector2i = DisplayServer.window_get_size()
	var static_mem_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var os_name: String = OS.get_name()
	var model_name: String = OS.get_model_name()

	_metrics_label.text = (
		"Phase 0 Device Test\n"
		+ "FPS: %d | Avg: %.2f ms | Peak: %.2f ms\n" % [fps, avg_frame_ms, max_frame_ms]
		+ "Renderer: %s\n" % renderer
		+ "GPU: %s (%s)\n" % [gpu_name, gpu_api]
		+ "OS: %s | Model: %s\n" % [os_name, model_name]
		+ "Window: %dx%d | Static Mem: %.1f MB" % [vp_size.x, vp_size.y, static_mem_mb]
	)
