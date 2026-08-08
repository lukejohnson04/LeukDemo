BUILD_TYPE :: enum #specified {
    RELEASE :: 0;
    DEBUG :: 1;
    PROFILE :: 2;
}

BUILD :: BUILD_TYPE.DEBUG;

#add_context game_state: *Game_State;

#program_export
update_and_render :: (game_memory: *void, input_state: *Input_State, window: *SDL_Window, just_reloaded_dll: *bool, imgui_context: *ImGui.ImGuiContext) -> s32 {
    game_state := cast(*Game_State) game_memory;
    Remap_Context();
    context.game_state = game_state;
    using context.game_state;

    if memory_initialized == false {
        ImGui.SetCurrentContext(imgui_context);
        on_startup();
        input = input_state;
        memory_initialized = true;
    }

    if just_reloaded_dll.* {
        gl_load(*gl);
        ImGui.SetCurrentContext(imgui_context);
        input = input_state;
        just_reloaded_dll.* = false;
    }

    if input.just_pressed[SDL_SCANCODE_ESCAPE] {
        input.just_closed_window = true;
        return 0;
    }

    if input.just_closed_window {
        input.just_closed_window = true;
        return 0;
    }

    // Render begin
    set_framebuffer(*main_framebuffer);
    clear_framebuffer(0.1, 0.6, 0.1, 1.0);

    ImGui_ImplSdl_NewFrame(window);
    ImGui.NewFrame();
    ImGui.Render();
    ImGui_ImplSdl_RenderDrawLists(ImGui.GetDrawData());


    set_framebuffer(null);
    
    draw_texture(main_framebuffer.tex, source = .{}, dest = .{0, 0, WINDOW_WIDTH, WINDOW_HEIGHT});

    SDL_GL_SwapWindow(window);


    reset_temporary_storage();
    return 1;
}

WINDOW_WIDTH :: 1280;
WINDOW_HEIGHT :: 720;
WINDOW_SIZE :: Vector2.{xx WINDOW_WIDTH, xx WINDOW_HEIGHT};

VSYNC :: true;

#load "game_state.jai";
#load "engine/input.jai";
#load "engine/imgui.jai";
#load "engine/render/render.jai";
#load "engine/math.jai";

#import "Basic";
#import "String";
#import "SDL";
#import "SDL_ttf";
#import "SDL_mixer";
#import "GL";
#import "File";
#import "stb_image";
#import "freetype";


File_Utilities :: #import "File_Utilities";
Random :: #import "Random";
Sort :: #import "Sort";
#import "Remap_Context"(VERBOSE = false);