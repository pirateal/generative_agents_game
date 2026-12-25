extends SceneTree

const SOLVER_PATH := "res://scripts/structural/structural_solver.gd"


func _initialize() -> void:
	var source: String = FileAccess.get_file_as_string(SOLVER_PATH)
	if source.is_empty():
		push_error("Could not read structural solver source at %s." % SOLVER_PATH)
		quit(1)
		return

	# Compile the source directly so the parser reports the original error.
	source = source.replace("class_name StructuralSolver", "")
	var probe_script := GDScript.new()
	probe_script.source_code = source
	var compile_error: Error = probe_script.reload()
	if compile_error != OK:
		push_error("Structural solver compile probe failed: %s." % error_string(compile_error))
		quit(1)
		return

	print("Structural solver source compiled successfully.")
	quit(0)
