
Runtime_State :: struct {
    // Global state - Memory that exists for the entire length of the program
    memory_initialized := false;

    global_timer: float;
    delta: float;
    prev_frame_time: float;
    
    intermediate_vao: GLuint;
    intermediate_vbo: GLuint;

    input: *Input_State;

    main_framebuffer: Framebuffer;

    shader_texture: Shader;

    cube_mesh: Mesh; 
    // Dogshit;
    world_meshes: [..] Mesh;
    textures: [128] Texture_File_Entry;

    test_scene: Test_Scene;
    camera: Camera3D;
}

Texture_File_Entry :: struct {
    is_active := 0;
    handle: Texture_Handle;
    texture: Texture;
    path: string;
    char_buffer: [128] u8;
}

get_texture :: (path: string) -> Texture_Handle {
    using context.runtime;
    for *texture: textures {
        if texture.is_active == 0 {
            texture.* = {};
            texture.handle = {id = xx it_index};
            texture.is_active = 1;
            texture.texture = load_texture(path);
            memcpy(texture.char_buffer.data, path.data, path.count);
            texture.path.data = texture.char_buffer.data;
            texture.path.count = path.count;

            return texture.handle;
        }

        if path == texture.path {
            return texture.handle;
        }
    }


    return Texture_Handle_Null;
}

on_startup :: () {
    context.runtime.* = .{};
    using context.runtime;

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

    // Load vertices
    file_content, success := read_entire_file("data/level.bin");
    if !success {
        print("Failed to read file!\n");
        return;
    }

    ptr := *file_content[0];
    mesh_count := read(*ptr, s32);
    print("Mesh count: %\n", mesh_count);

    // Iterate through meshes
    for 0..mesh_count-1 {
        mesh := array_add(*world_meshes);
        mesh_init(mesh);
        // Texture address length
        texture_address_length := (cast(*s32) ptr).*;
        ptr += size_of(s32);
        // Texture address
        // mesh.texture_address_length = texture_address_length;
        str: string;
        str.count = texture_address_length;
        str.data = talloc(texture_address_length);
        for 0..texture_address_length-1 {
            str[it] = (cast(*u8) ptr).*;
            if str[it] == #char "\\" {
                str[it] = #char "/";
            }
            ptr += size_of(u8);
        }
        mesh.texture = get_texture(str);
        // if str == "B:/Desktop/SBS - Tiny Texture Pack - 256x256/256x256/Roofs/Roofs_18-256x256.png" {
        //     mesh.texture = get_texture(str);grass_texture;
        // } else if str == "B:/dev/JaiPrototypes/LeukDemo/data/art/caden.png" {
        //     mesh.texture = *caden_texture;
        // } else if str == "B:/dev/JaiPrototypes/LeukDemo/data/art/CubeTexture.png" {
        //     mesh.texture = *cube_texture;
        // } else if str == "B:/dev/JaiPrototypes/LeukDemo/data/art/Ring.png" {
        //     mesh.texture = *ring_texture;
        // } else if str == "B:/dev/JaiPrototypes/LeukDemo/data/art/tree.png" {
        //     mesh.texture = *tree_texture;
        // } else {
        //     print("Texture % could not be found!\n", str);
        //     mesh.texture = *cube_texture;
        // }
        // Vertex count
        vert_count := (cast(*s32) ptr).*;
        ptr += size_of(s32);

        for 0..vert_count-1 {
            vert := (cast(*Vertex)(ptr)).*;
            vert.uv.y = 1.0 - vert.uv.y;
            ptr += size_of(Vertex);
            put_vertex(mesh, vert);
        }
        mesh_generate(mesh);
    }


    if !create_shader(*shader_texture, "data/shaders/texture.vert", "data/shaders/texture.frag") {
        print("Fuck\n");
    }
    // load_shader_from_disk(*shader_grid, "source/engine/editor/grid.vert", "source/engine/editor/grid.frag");
    // load_shader_from_disk(*shader_text, "data/shaders/text.vert", "data/shaders/text.frag");
    // load_shader_from_disk(*shader_color, "data/shaders/color.vert", "data/shaders/color.frag");

    use_shader(shader_texture);
    uniform(shader_texture, "texture1", 0);

    if !success {
        print("Error: failed to load cube texture!\n");
    }
    test_scene.on_ready(*test_scene);
    // if !create_shader(*shader_texture, "data/shaders/texture.frag", "data/shaders/texture.vert") {
    //     print("ERROR: Failed to load shader from disk! Frag path: %\tVert path: %\n", "huh", "erm");
    //     return;
    // }

    // SDL_ShowCursor(0);
    // SDL_CaptureMouse(SDL_TRUE);
    // SDL_SetRelativeMouseMode(SDL_TRUE);
}

read :: (ptr: **u8, $T: Type) -> T {
    value: T;
    value = (cast(*T) ptr.*).*;
    ptr.* += size_of(T);
    return value;
}



