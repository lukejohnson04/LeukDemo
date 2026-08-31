
BUILD_TYPE :: enum #specified {
    RELEASE :: 0;
    DEBUG :: 1;
    PROFILE :: 2;
}

BUILD :: BUILD_TYPE.DEBUG;

#add_context runtime: *Runtime_State;

#program_export
update_and_render :: (game_memory: *void, input_state: *Input_State, window: *SDL_Window, just_reloaded_dll: *bool, imgui_context: *ImGui.ImGuiContext) -> s32 {
    runtime := cast(*Runtime_State) game_memory;
    Remap_Context();
    context.runtime = runtime;
    using context.runtime;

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

    test_scene.process = Test_Scene.{}.process;
    test_scene.process(delta);

    // Render begin
    glEnable(GL_DEPTH_TEST);
    set_framebuffer(null);

    clear_framebuffer(0.1, 0.6, 0.1, 1.0);

    // Camera must be entirely rewritten
    camera_move_with_keys(*camera);
    camera_look_with_mouse(*camera);

    view := make_look_at_matrix(camera.pos, camera.pos + camera.front, camera.up, false);
    FOV := 40;
    height_ratio := cast(float32)(WINDOW_WIDTH) / cast(float32)(WINDOW_HEIGHT);
    projection := make_projection_matrix(FOV * (PI/180), height_ratio, 0.1, 1000);

    // zoom := 8.0;
    // projection := orthographic_projection_matrix(-zoom * height_ratio, zoom * height_ratio, -zoom, zoom, -50.0, 50.0);
    model := Matrix4_Identity;
    radians := global_timer;

    use_shader(shader_texture);
    uniform(shader_texture, "projection", projection);
    uniform(shader_texture, "view", view);
    uniform(shader_texture, "model", model);

    ImGui_ImplSdl_NewFrame(window);
    ImGui.NewFrame();
    ImGui.Render();
    ImGui_ImplSdl_RenderDrawLists(ImGui.GetDrawData());


    // Draw mesh
    for 0..world_meshes.count-1 {
        mesh : *Mesh = *world_meshes[it];
        bind_texture(mesh.texture);
        mesh_draw(mesh);
    }

    base_model := model;


    // set_framebuffer(null);
    // draw_texture(main_framebuffer.tex, source = .{}, dest = .{0, 0, WINDOW_WIDTH, WINDOW_HEIGHT});

    SDL_GL_SwapWindow(window);

    curr_frame_time := cast(float32) seconds_since_init();
    delta = xx (curr_frame_time - prev_frame_time);
    prev_frame_time = curr_frame_time;
    global_timer += xx delta;


    reset_temporary_storage();
    return 1;
}

WINDOW_WIDTH :: 1280;
WINDOW_HEIGHT :: 720;
WINDOW_SIZE :: Vector2.{xx WINDOW_WIDTH, xx WINDOW_HEIGHT};

VSYNC :: true;

#load "runtime.jai";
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
#load "engine/mesh.jai";
#load "scene.jai";
#load "engine/camera.jai";

File_Utilities :: #import "File_Utilities";
Random :: #import "Random";
Sort :: #import "Sort";
#import "Remap_Context"(VERBOSE = false);
