
Game_State :: struct {
    // Global state - Memory that exists for the entire length of the program
    memory_initialized := false;

    intermediate_vao: GLuint;
    intermediate_vbo: GLuint;

    input: *Input_State;

    main_framebuffer: Framebuffer;
}

on_startup :: () {
    context.game_state.* = .{};
    using context.game_state;

    gl_load(*gl);
    SDL_GL_SetSwapInterval(cast(s32) VSYNC);

    {
        time := current_time_monotonic();
        seed := to_microseconds(time);
        Random.random_seed((cast(*u64) *seed).*);
    }

    glGenVertexArrays(1, *intermediate_vao);
    glGenBuffers(1, *intermediate_vbo);

    main_framebuffer = create_framebuffer(WINDOW_WIDTH, WINDOW_HEIGHT);


    // SDL_ShowCursor(0);
    // SDL_CaptureMouse(SDL_TRUE);
    // SDL_SetRelativeMouseMode(SDL_TRUE);
}
