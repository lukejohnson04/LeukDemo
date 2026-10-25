
window : *SDL_Window;

#import "Remap_Context";

main :: () {

    #if OS == .WINDOWS {
        Windows :: #import "Windows";
        Windows.SetProcessDPIAware();

        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);
    }

    if SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_JOYSTICK ) != 0 {
        print("Failed to initialize SDL!\n");
        return;
    }

    if TTF_Init() != 0 {
        print("Error: %s\n", TTF_GetError()); 
        return;
    }

    if Mix_OpenAudio( 44100, MIX_DEFAULT_FORMAT, 2, 2048 ) < 0 {
        print("SDL_mixer could not initialize! SDL_mixer Error: %\n", Mix_GetError());
        return;
    }

    glEnable(GL_MULTISAMPLE);

    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, cast(s32) SDL_GL_CONTEXT_PROFILE_CORE);

    SDL_GL_SetAttribute(SDL_GL_MULTISAMPLEBUFFERS, 1);
    SDL_GL_SetAttribute(SDL_GL_MULTISAMPLESAMPLES, 4);


    window = SDL_CreateWindow("Hello",
                              SDL_WINDOWPOS_UNDEFINED,
                              SDL_WINDOWPOS_UNDEFINED,
                              WINDOW_WIDTH,
                              WINDOW_HEIGHT,
                              SDL_WINDOW_OPENGL | SDL_WINDOW_SHOWN);

    glContext : SDL_GLContext = SDL_GL_CreateContext(window);
    if !glContext {
        print("Error making SDL GL context!\n");
    }

    SDL_GL_MakeCurrent(window, glContext);

    gl_load(*gl);

    imgui_context := ImGui.CreateContext();
    ImGui.SetCurrentContext(imgui_context);
    ImGui_ImplSdl_Init(window);

    // Setup style
    ImGui.StyleColorsDark();

    io := ImGui.GetIO();

    glViewport(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT);
    glEnable(GL_BLEND);
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

    SDL_GL_SetSwapInterval(cast(s32) VSYNC);
    SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);
    SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);

    global_game_code: win32_game_code;
    LoadGameCode(*global_game_code);

    // 1 GB Ram
    MEMORY_SIZE :: 1024*1024*1024;
    game_memory: [] u8;
    game_memory.data = VirtualAlloc(null, MEMORY_SIZE, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
    game_memory.count = MEMORY_SIZE;
    
    if game_memory.data == null {
        print("Error: Failed to allocate game memory!\n");
    }

    input := Input_State.{};
    last_refresh_time := seconds_since_init();
    last_dll_time := last_refresh_time;
    need_to_refresh := false;

    just_reloaded_dll := false;
    old_write_time := global_game_code.LastWriteTime;

    // sound_init();
    // music: Sound_Data;
    // music = load_audio_file("./data/audio/pizzaparlorclubpenguin.ogg");
    // if !music.loaded exit(1);
    // start_music(*music);
    while input.just_closed_window == false {
        curr_time := seconds_since_init();
        time := curr_time - last_refresh_time;

        if time > 0.1 {
            last_refresh_time = curr_time;
            new_WriteTime := Win32GetLastWriteTime(".build/game.dll");

            if (CompareFileTime(*new_WriteTime, *global_game_code.LastWriteTime) != 0) {
                need_to_refresh = true;
                if (CompareFileTime(*new_WriteTime, *old_write_time) != 0) {
                    last_dll_time = seconds_since_init();
                    old_write_time = new_WriteTime;
                }
            }
        }

        if need_to_refresh && curr_time - last_dll_time > 0.1 {
            print("Unloading dll\n");
            UnloadGameCode(*global_game_code);
            LoadGameCode(*global_game_code);
            just_reloaded_dll = true;
            need_to_refresh = false;
        }

        poll_input(*input);
        if global_game_code.UpdateAndRender != null {
            global_game_code.UpdateAndRender(game_memory, *input, window, *just_reloaded_dll, imgui_context);
            // Sound.update();
        }
    }

    SDL_DestroyWindow(window);
    SDL_Quit();
}


WINDOW_WIDTH :: 1280;
WINDOW_HEIGHT :: 720;
WINDOW_SIZE :: Vector2.{xx WINDOW_WIDTH, xx WINDOW_HEIGHT};

VSYNC :: true;

#import "Windows";
#import "String";
#import "SDL";
#import "SDL_ttf";
#import "SDL_mixer";
#import "GL";
#import "File";
#import "stb_image";

using Sound :: #import "Sound_Player"(VERBOSE = false);

// For "get_path_of_running_executable()"
#import "System";

#load "engine/sound.jai";
#load "engine/imgui.jai";
#load "engine/math.jai";
#load "engine/input.jai";
#load "engine/win32/code_reload.jai";