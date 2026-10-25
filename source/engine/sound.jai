

started_music := false;

sound_init :: () {

    base_path := path_strip_filename(get_path_of_running_executable());

    /* Play music */
    // music.* = load_audio_file(tprint("%/data/audio/lux_aeterna.ogg", base_path));
    // if !music.loaded exit(1);
    // start_music(music);

    /* See devices */
    // devices := get_devices();
    // print("devices: %\n", devices);

    success := Sound.sound_player_init(.{});
    assert(success, "ERROR: Failed to init sound system!");
}

start_music :: (music: *Sound_Data) {
    stream := make_stream(music, .MUSIC);
    set_repeating(stream, true);
    stream.play_cursor += 30 * cast(float)(stream.sound_data.sampling_rate) * stream.current_rate;
    start_playing(stream);
    started_music = true;
}
