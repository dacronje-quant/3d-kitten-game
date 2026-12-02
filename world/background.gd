class_name Background
extends RefCounted
## Big jobs (building a kitten, an island, unpacking pictures) done by a worker thread, so
## the game doesn't freeze meanwhile:
##   await Background.run(func() -> void: ..., "what it is")
## The job must not touch anything that is in the scene tree.

static var _running: Array[int] = []


static func run(work: Callable, what: String) -> void:
	var task := WorkerThreadPool.add_task(work, false, what)
	_running.append(task)
	var tree := Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_running.erase(task)


## The game is closing: a job that is still going would find its own script gone, so it
## gets a moment to finish. (It asks the renderer things, which only this thread answers:
## simply waiting for it would be for ever.)
static func finish() -> void:
	var until := Time.get_ticks_msec() + 4000
	for task in _running:
		while not WorkerThreadPool.is_task_completed(task) and Time.get_ticks_msec() < until:
			RenderingServer.force_sync()
			OS.delay_msec(1)
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
	_running.clear()
