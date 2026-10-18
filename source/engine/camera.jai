Camera3D :: struct {
    pos: Vector3;
    yaw : float32 = -90;
    pitch : float32 = 0;
    roll : float32 = 0;

    front: = Vector3.{0, 0, -1};
    up: = Vector3.{0, 1, 0};
    right: = Vector3.{1, 0, 0};
}

EMPTY_OFFSET_CAMERA :: #run create_offset_camera();

create_offset_camera :: () -> Camera3D {
    camera: Camera3D;
    camera.yaw = 0;

    camera.front = {};
    camera.up = {};
    camera.right = {};
    return camera;
}

apply_offset_camera :: (camera: *Camera3D, camera_offset: Camera3D) {
    camera.pos += camera_offset.pos;
    camera.pitch += camera_offset.pitch;
    camera.yaw += camera_offset.yaw;
    camera.roll += camera_offset.roll;
    update_orientation_vectors(camera);
}

WORLD_UP :: Vector3.{0, 1, 0};

Camera2D :: struct {
    pos: Vector2;
    zoom : float = 1;
}


camera_view_matrix :: (using camera: Camera2D, camera_width := WINDOW_WIDTH, camera_height := WINDOW_HEIGHT) -> Matrix4 {
    view := Matrix4_Identity;
    mult := 1.0 / zoom;
    CAMERA_SIZE := Vector2.{camera_width * mult, camera_height * mult};
    view = scale(view, .{zoom, zoom, 1});
    view = translate(view, .{-pos.x, -pos.y, 0});
    view = translate(view, .{CAMERA_SIZE.x * 0.5, CAMERA_SIZE.y * 0.5, 0});
    return view;
}

update_orientation_vectors :: (camera: *Camera3D) {
    camera_direction : Vector3;
    camera_direction.x = cos(radians(camera.yaw)) * cos(radians(camera.pitch));
    camera_direction.y = sin(radians(camera.pitch));
    camera_direction.z = sin(radians(camera.yaw)) * cos(radians(camera.pitch));

    front := normalize(camera_direction);
    yaw_radians := radians(camera.yaw);
    right := Vector3.{-sin(yaw_radians), 0, cos(yaw_radians)};
    up := normalize(cross(right, front));

    up    = normalize(rotate_around_axis(up,    front, camera.roll));
    right = normalize(rotate_around_axis(right, front, camera.roll));

    camera.front = front;
    camera.right = right;
    camera.up = up;
}

camera_set_front :: (camera: *Camera3D, front: Vector3) {
    assert(front != {0, 0, 0}, "Cannot set front of camera to zero vector.");

    direction := normalize(front);
    horizontal := sqrt(direction.x * direction.x +
                       direction.z * direction.z);

    camera.pitch = degrees(atan2(direction.y, horizontal));

    if horizontal > 0 {
        camera.yaw = degrees(atan2(direction.z, direction.x));
    }

    update_orientation_vectors(camera);
}

camera_look_in_direction :: (camera: *Camera3D, dir: Vector3, lock_y := false) {
    camera.yaw = degrees(atan2(dir.z, dir.x));
    if lock_y == false {
        camera.pitch = degrees(asin(dir.y));

        if camera.pitch > 89   camera.pitch = 89;
        if camera.pitch < -89  camera.pitch = -89;
    }
    update_orientation_vectors(camera);
}

camera_look_at :: (camera: *Camera3D, pos: Vector3, lock_y := false) {
    camera_look_in_direction(camera, normalize(pos - camera.pos), lock_y);
}

camera_rotate :: (camera: *Camera3D, angle: float32) {
    camera.roll += angle;
    update_orientation_vectors(camera);
}

rotate_around_axis :: (v: Vector3, axis: Vector3, angle: float32) -> Vector3 {
    a := normalize(axis);
    c := cos(angle);
    s := sin(angle);

    return v *c + cross_product(a, v) * s + a * dot(a, v) * (1 - c);
}

camera_look_with_mouse :: (camera: *Camera3D, y_axis := true) {
    using camera;
    input := context.runtime.input;

    // Mouse and joystick. Actually. Lol
    joystick_sensitivity := 2.0;
    mouse_sensitivity := 0.25;
    
    yaw_move_mouse := input.mouse_motion_x * mouse_sensitivity;
    yaw_move_joystick := input.joystick.right_stick.x * joystick_sensitivity;
    yaw_move := yaw_move_mouse + yaw_move_joystick;

    yaw += yaw_move;
    if y_axis {
        pitch -= input.mouse_motion_y * mouse_sensitivity;
    }
    if pitch > 89   pitch = 89;
    if pitch < -89  pitch = -89;
    
    update_orientation_vectors(camera);
}


camera_move_with_keys :: (camera: *Camera3D) {
    camera_speed :: 0.025;
    input := context.runtime.input;

    move_forward := camera.front;
    move_forward.y = 0;
    move_forward = normalize(move_forward);
    if input.is_pressed[SDL_SCANCODE_W] {
        camera.pos += camera_speed * move_forward;
    } if input.is_pressed[SDL_SCANCODE_S] {
        camera.pos -= camera_speed * move_forward;
    } if input.is_pressed[SDL_SCANCODE_A] {
        camera.pos -= normalize(cross_product(move_forward, WORLD_UP)) * camera_speed;
    } if input.is_pressed[SDL_SCANCODE_D] {
        camera.pos += normalize(cross_product(move_forward, WORLD_UP)) * camera_speed;
    }
    if input.is_pressed[SDL_SCANCODE_SPACE] {
        camera.pos += camera_speed * WORLD_UP;
    } if input.is_pressed[SDL_SCANCODE_LSHIFT] {
        camera.pos -= camera_speed * WORLD_UP;
    }
    update_orientation_vectors(camera);
}

get_mouse_world_pos :: (camera: Camera2D) -> Vector2 {
    pos := get_mouse_position();
    
    screenCenter := Vector2.{WINDOW_WIDTH/2, WINDOW_HEIGHT/2};
    translated := pos - screenCenter;
    scaled := translated * (1/camera.zoom);
    worldPos := camera.pos + scaled;

    return worldPos;
}

camera_zoom :: (using camera: *Camera2D, zoom_into: Vector2, zoom_factor: float32, camera_width := WINDOW_WIDTH, camera_height := WINDOW_HEIGHT) {
    screen_half := Vector2.{ camera_width * 0.5, camera_height * 0.5 };

    world_before := camera.pos + (zoom_into - screen_half) * (1.0 / camera.zoom);
    camera.zoom *= zoom_factor;
    world_after := camera.pos + (zoom_into - screen_half) * (1.0 / camera.zoom);

    camera.pos += world_before - world_after;
}

get_camera_rect :: (camera: Camera2D, camera_width := WINDOW_WIDTH, camera_height := WINDOW_HEIGHT) -> Rect {
    rect: Rect;
    zoom := 1.0 / camera.zoom;
    camera_size := Vector2.{camera_width * zoom, camera_height * zoom};
    rect.w = camera_size.x;
    rect.h = camera_size.y;
    rect.x = camera.pos.x - rect.w / 2.0;
    rect.y = camera.pos.y - rect.h / 2.0;
    return rect;
}
