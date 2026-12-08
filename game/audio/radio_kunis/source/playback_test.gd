extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var manifest_path := "res://audio/radio_kunis/manifest.json"
    var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
    var event_id: String = manifest.event_clips["radio.creditor.overdue"]
    if event_id != "debt_greeting" or event_id in manifest.rotation_ids:
        push_error("Нарушена маршрутизация звонка кредитора")
        quit(1)
        return
    var capture := AudioEffectCapture.new()
    capture.buffer_length = 1.0
    AudioServer.add_bus_effect(0, capture)
    var player := AudioStreamPlayer.new()
    root.add_child(player)
    for id in manifest.clips:
        var spec: Dictionary = manifest.clips[id]
        var stream: AudioStreamOggVorbis = load(spec.path)
        if not stream or absf(stream.get_length() - spec.duration_seconds) > 0.05:
            push_error("Некорректный импорт " + str(id))
            quit(1)
            return
        player.stream = stream
        capture.clear_buffer()
        player.play()
        await create_timer(0.75).timeout
        var samples := capture.get_buffer(capture.get_frames_available())
        var peak := 0.0
        for frame in samples:
            peak = maxf(peak, absf(frame.x))
        if peak < 0.001 or not player.playing:
            push_error("Пустой аудиобуфер " + str(id))
            quit(1)
            return
        print("PASS ", id, " ", stream.get_length(), "s; peak ", peak)
        player.stop()
    player.stream = null
    player.queue_free()
    AudioServer.remove_bus_effect(0, 0)
    capture = null
    await create_timer(0.3).timeout
    call_deferred("quit", 0)
