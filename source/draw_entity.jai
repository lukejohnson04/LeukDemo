
draw_entities :: (entities: [] Entity) {
    glEnable(GL_DEPTH_TEST);

    for *entity: entities {
        draw_entity(entity);
    }
}

draw_entity :: (entity: *Entity) {
    // READ ONLY: Do not modify entity!
    // We should find some assert way to make sure it doesn't change
    texture: Texture_Handle;
    if is_player(entity) {
        return;
    }

    if entity.type == .GUY {
        texture = get_texture("./data/art/guy.png");
    } else if entity.type == .BANANA {
        texture = get_texture("./data/art/banana.png");
    }

    bind_texture(texture);
    mesh: Mesh;
    mesh_init(*mesh);

    rect: Rect;
    radius: float32;
    height: float32;

    // Render relative to camera
    dir_to_entity := entity.pos - context.runtime.camera.pos;
    dir_to_entity.y = 0;
    dir_to_entity = normalize(dir_to_entity);
    angle_to_entity := vector_to_radians({dir_to_entity.x, dir_to_entity.z});
    angle_to_entity = normalize_angle(angle_to_entity);
    entity_angle := vector_to_radians({entity.front.x, entity.front.z});
    entity_angle = normalize_angle(entity_angle);

    view_angle := normalize_angle(entity_angle - angle_to_entity);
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

    if is_item(entity) {
        // Items
        if entity.type == .BANANA {
            rect = {0, 0, 200, 200};
            radius = 0.25;
            height = 0.25;
        }
    } else {
        radius = 0.5;
        height = 0.75;
        // Characters
        if entity.state == .PUNCHED {
            rect.x = 152;
        } else if entity.state == .FLYING {
            rect.x = 152 * 2;
        } else if entity.state == .ON_GROUND {
            rect.x = 152 * 3;
        } else if entity.state == .STANDING_UP {
            rect.x = 152 * 4;
        // } else if entity.state == .Flailing {
        //     rect.x = xx (152 * (6 + entity.frame));
        // } else if entity.state == .Slipping {
        //     rect.x = 152 * 8;
        } else if entity.state == .STANDING {
            rect.x = xx (152 * (entity.frame));
        } else if entity.state == .PUNCHING {
            rect.x = xx (152 * (18 + entity.frame));
        // } else if entity.state == .Winding_Up_Throw {
            // rect.x = xx (152 * 18);
        // } else if entity.state == .Throwing {
            // rect.x = xx (152 * 19);
        }
    }

    mesh_generate_billboard(*mesh, rect, texture, radius, height, entity.pos, flip_x = flip_x);
    mesh_generate(*mesh);
    mesh_draw(*mesh);
    mesh_free(*mesh);
}