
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
    shader_color: Shader;

    cube_mesh: Mesh;
    // Dogshit;
    world_meshes: [..] Mesh;
    textures: [..] Texture_File_Entry;
    offset := 0.0;

    player: *Entity;
    guy: *Entity;

    run_anim_playing := false;
    run_anim_counter := 0.0;
    run_anim_frame := 0;

    no_clip: bool;

    camera: Camera3D;
    player_punch_camera_zoom_offset: float;
    head_kick_offset: Camera3D = EMPTY_OFFSET_CAMERA;
    hurt_mask_visibility := 0.0;

    tweens: [..] Tween;
    entities: [..] Entity;

    music: Sound_Data;

    stack_size := 0;
    stack_memory: *void;
    stack_top: *void;
}

alloc_stack :: (size: s32) -> *void {
    using context.runtime;
    assert(context.runtime.stack_size + size < STACK_SIZE, "Error: Tried to allocate from stack but stack is full!");
    ptr := context.runtime.stack_top;
    context.runtime.stack_size += size;
    context.runtime.stack_top += size;
    assert(context.runtime.stack_top == context.runtime.stack_memory + context.runtime.stack_size, "Error: Stack top and stack_memory + stack_size are out of sync!");

    return ptr;
}

STACK_SIZE :: 1024 * 1024 * 256;

init_memory :: () {
    using context.runtime;

    // Init stack memory
    context.runtime.stack_memory = context.runtime + 1;
    context.runtime.stack_top = context.runtime.stack_memory;
    context.runtime.stack_size = 0;

    MAX_TEXTURES :: 128;
    MAX_TWEENS :: 1024;
    MAX_ENTITIES :: 128;
    
    init_array_on_stack(*textures, MAX_TEXTURES);
    init_array_on_stack(*tweens, MAX_TWEENS);
    init_array_on_stack(*entities, MAX_ENTITIES);
}

init_array_on_stack :: (array: *[..] $T, elems: s32) {
    array.data = alloc_stack(elems * size_of(T));
    array.count = 0;
    array.allocated = elems;
    array.allocator = Allocator.{
        proc = fixed_array_allocator,
        data = array.data
    };
}

fixed_array_allocator :: (
    mode: Allocator_Mode,
    size: s64,
    old_size: s64,
    old_memory: *void,
    allocator_data: *void
) -> *void {
    assert (false, "Cannot allocate, it is a fixed array and out of space!");

    return null;
}



Texture_File_Entry :: struct {
    is_active := 0;
    handle: Texture_Handle;
    texture: Texture;
    path: string;
    char_buffer: [128] u8;
}

get_texture_from_handle :: (handle: Texture_Handle) -> Texture {
    assert(handle.id < context.runtime.textures.count, "Error: Texture array larger than texture id!");
    return context.runtime.textures[handle.id].texture;
}

get_texture :: (path: string) -> Texture_Handle {
    using context.runtime;

    for *texture: textures {
        if path == texture.path {
            return texture.handle;
        }
    }

    texture := array_add(*textures);
    texture.* = {};
    texture.handle = {id = xx (textures.count - 1)};
    texture.is_active = 1;
    texture.texture = load_texture(path);
    memcpy(texture.char_buffer.data, path.data, path.count);
    texture.path.data = texture.char_buffer.data;
    texture.path.count = path.count;
    print("New texture added: % %\n", path.count, path);

    return texture.handle;
}

on_startup :: () {
    context.runtime.* = .{};
    using context.runtime;

    init_memory();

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

    // We must include this line. For some reason texture with id 0 does not work properly.
    // get_texture("./data/art/caden.png");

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
        print("Couldn't create texture shader!\n");
    }

    if !create_shader(*shader_color, "data/shaders/color.vert", "data/shaders/color.frag") {
        print("Couldn't create color shader!\n");
    }

    use_shader(shader_texture);
    uniform(shader_texture, "texture1", 0);

    if !success {
        print("Error: failed to load cube texture!\n");
    }

    SDL_ShowCursor(0);
    SDL_CaptureMouse(SDL_TRUE);
    SDL_SetRelativeMouseMode(SDL_TRUE);
    player = create_entity(*entities);
    player.pos = {0, -1, 0};

    guy = create_entity(*entities);
    guy.type = .GUY;
    guy.pos = {1, -1, 0};


    // sound_init();
    // music = load_audio_file("./data/audio/lux_aeterna.ogg");
    // if !music.loaded exit(1);
    // start_music(*music);


}

head_bob :: () {
    using context.runtime;
    first := create_tween(*offset, 0.0, 0.1, 0.25);
    next := create_tween(*offset, 0.1, 0.0, 0.25);
    add_tween(first.handle, next.handle, tweens);
}


head_kick_tween :: () {
    using context.runtime;

    tw_pitch            := create_tween(*head_kick_offset.pitch, 0.0, 10.0, 0.05);
    tw_roll             := create_tween(*head_kick_offset.roll, 0.0, 0.3, 0.05);
    tw_pitch_second     := create_tween(*head_kick_offset.pitch, 10, 0.0, 0.1);
    tw_roll_second      := create_tween(*head_kick_offset.roll, 0.3, 0, 0.1);

    add_tween(tw_pitch.handle, tw_pitch_second.handle, tweens);
    add_tween(tw_roll.handle, tw_roll_second.handle, tweens);

    if context.runtime.player.hp != 0 {
        create_tween(*hurt_mask_visibility, 0.5, 0, 0.5);
    } else {
        create_tween(*hurt_mask_visibility, 0.5, 0.8, 0.5);
    }
}

read :: (ptr: **u8, $T: Type) -> T {
    value: T;
    value = (cast(*T) ptr.*).*;
    ptr.* += size_of(T);
    return value;
}



