
BUILD_TYPE :: enum #specified {
    RELEASE :: 0;
    DEBUG :: 1;
    PROFILE :: 2;
}

BUILD :: BUILD_TYPE.DEBUG;

#add_context runtime: *Runtime_State;

#program_export
update_and_render :: (game_memory: [] u8, input_state: *Input_State, window: *SDL_Window, just_reloaded_dll: *bool, imgui_context: *ImGui.ImGuiContext) -> s32 {
    runtime := cast(*Runtime_State) game_memory.data;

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


    // Render begin
    glEnable(GL_DEPTH_TEST);
    set_framebuffer(null);

    clear_framebuffer(0.3, 0.5, 1.0, 1.0);

    if no_clip {
        camera_move_with_keys(*camera);
        camera_look_with_mouse(*camera);
    } else {
        camera_look_with_mouse(*camera);
        player.front = camera.front;

        camera.pos = player.pos + {0, 0.5, 0};
    }
    

    if input.just_pressed[SDL_SCANCODE_GRAVE] {
        no_clip = !no_clip;
    }

    tweens_update(*tweens, delta);
    update_entities(entities, delta);

    render_camera := camera;
    render_camera.pos.y += offset;
    view := make_look_at_matrix(render_camera.pos, render_camera.pos + render_camera.front, camera.up, false);
    view_2d := Matrix4_Identity;
    FOV := 45;
    height_ratio := cast(float32)(WINDOW_WIDTH) / cast(float32)(WINDOW_HEIGHT);
    projection := make_projection_matrix(FOV * (PI/180), height_ratio, 0.1, 1000);
    projection_2d := orthographic_projection_matrix(0, WINDOW_WIDTH, WINDOW_HEIGHT, 0, -1, 1);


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
        if mesh.texture.id == 0 {
            bind_texture(mesh.texture);
        } else {
            bind_texture(mesh.texture);
        }
        mesh_draw(mesh);
    }

    base_model := model;

    guy_texture := get_texture("./data/art/guy.png");
    bind_texture(guy_texture);
    mesh: Mesh;
    mesh_init(*mesh);

    rect: Rect;
    // Pick rotation
    dir_to_enemy := guy.pos - camera.pos;
    dir_to_enemy.y = 0;
    dir_to_enemy = normalize(dir_to_enemy);
    angle_to_enemy := vector_to_radians({dir_to_enemy.x, dir_to_enemy.z});
    angle_to_enemy = normalize_angle(angle_to_enemy);
    entity_angle := vector_to_radians({guy.front.x, guy.front.z});
    entity_angle = normalize_angle(entity_angle);

    view_angle := normalize_angle(entity_angle - angle_to_enemy);
    flip_x: bool;
    rect.w = 152;
    rect.h = 152;
    // Front
    if view_angle >= PI * 0.75 && view_angle <= PI * 1.25 {
    } else if view_angle > PI * 1.25 && view_angle < PI * 1.75 {
        // Left
        rect.y += 152 * 2;
        flip_x = true;
    } else if view_angle >= PI * 1.75 || view_angle <= PI * 0.25 {
        // Back
        rect.y += 152 * 1;
    } else if view_angle > PI * 0.25 && view_angle < PI * 0.75 {
        // Right
        rect.y += 152 * 2;
    }

    if input.just_pressed[SDL_SCANCODE_K] {
        player.item = .BANANA;
    }

    mesh_generate_billboard(*mesh, rect, guy_texture, 0.5, 0.75, guy.pos, flip_x = flip_x);
    mesh_generate(*mesh);
    mesh_draw(*mesh);
    mesh_free(*mesh);

    // Draw fists
    {
        glDisable(GL_DEPTH_TEST);
        texture_fists := get_texture("./data/art/fists.png");
        use_shader(shader_texture);
        uniform(shader_texture, "view", view_2d);
        uniform(shader_texture, "projection", projection_2d);

        rect := Rect.{0, 0, 320, 240};


        bob_cycle :: head_bob;
        // Animation
        if player.item == .BANANA {
            rect.x = 14 * 320;
        } else if player.state == .PUNCHING {
            if player.right_hand {
                rect.x = 10 * 320;
            } else {
                rect.x = 9 * 320;
            }
            print("punching\n");
        } else if run_anim_playing {
            if run_anim_counter < 0.05 {
                if run_anim_frame != 1 {
                    bob_cycle();
                }
                run_anim_frame = 1;
            } else if run_anim_counter < 0.15 {
                run_anim_frame = 2;
            } else if run_anim_counter < 0.2 {
                run_anim_frame = 3;
            } else if run_anim_counter < 0.25 {
                run_anim_frame = 4;
            } else if run_anim_counter < 0.3 {
                if run_anim_frame != 5 {
                    bob_cycle();
                }
                run_anim_frame = 5;
            } else if run_anim_counter < 0.4 {
                run_anim_frame = 6;
            } else if run_anim_counter < 0.45 {
                run_anim_frame = 7;
            } else if run_anim_counter < 0.5 {
                run_anim_frame = 0;
            } else {
                run_anim_counter = 0;
                if run_anim_frame != 1 {
                    bob_cycle();
                }
                run_anim_frame = 1;
            }
            if (run_anim_frame == 0 || run_anim_frame == 4)  {
                if player.vel == {} {
                    run_anim_playing = false;
                    run_anim_counter = 0;
                } else if player.front.z == 0 && player.front.x != 0 {
                    run_anim_playing = false;
                    run_anim_counter = 0;
                }
            }
            rect.x += run_anim_frame * 320;
            run_anim_counter += delta * 0.5;
        }
        draw_texture(texture_fists, rect, {0, 40, WINDOW_WIDTH, WINDOW_HEIGHT});
    }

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
#load "engine/tween.jai";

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
// #load "scene.jai";
#load "engine/camera.jai";
#load "entity.jai";

File_Utilities :: #import "File_Utilities";
Random :: #import "Random";
Sort :: #import "Sort";
#import "Remap_Context"(VERBOSE = false);
