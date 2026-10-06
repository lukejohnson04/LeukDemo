
Entity :: struct {
    pos: Vector3;
    vel: Vector3;
    front: Vector3 = {1, 0, 0};
    target_dir: Vector3;

    state := Entity_State.STANDING;

    item: Entity_Type;

    right_hand: bool;
    timer: float64;

    frame: s32;

    // Stats
    s_MOVE_SPEED := 2.5;
    s_HITBOX_RADIUS := 0.2;
}

Entity_Type :: enum {
    NONE :: 0;
    GUY;
    BANANA;
}

Entity_State :: enum {
    STANDING;
    WINDING_UP_THROW;
    PUNCHING;
}

is_player :: (entity: *Entity) -> bool {
    return entity == context.runtime.player;
}

// Allocate an entity and do whatever first
// time instantiation is necessary
create_entity :: (entities: *[..] Entity) -> *Entity {
    entity := array_add(entities);
    entity.* = {};
    return entity;
}



entity_enter_state :: (entity: *Entity, state: Entity_State) {
    defer entity.state = state;
    if state == .STANDING {
        entity.vel = {0, 0, 0};
        
    } else if state == .WINDING_UP_THROW {

    } else if state == .PUNCHING {
        entity.timer = 0;
    }
}

punch_if_player_and_trying_to :: (entity: *Entity) {
    if context.runtime.input.mouse_just_pressed == false return;
    if entity.state != .STANDING {
        return;
    }
    entity_enter_state(entity, .PUNCHING);
}

move_if_player :: (entity: *Entity) {
    if is_player(entity) == false return;
    entity_move_with_keys(entity);
}

entity_update_state :: (entity: *Entity, delta: float64) {
    if entity.state == {
        case .STANDING; {
            punch_if_player_and_trying_to(entity);
            move_if_player(entity);
            entity.pos += entity.vel * delta;
        }
        case .PUNCHING; {
            move_if_player(entity);
            if entity == context.runtime.player {
                entity.timer += delta;
                if entity.timer > 0.15 {
                    print("Timer expired, leaving punch state.\n");
                    entity_enter_state(entity, .STANDING);
                }
            }
        }
    }
}

entity_update :: (entity: *Entity, delta: float64) {
    entity_update_state(entity, delta);
}

update_entities :: (entities: [] Entity, delta: float64) {
    for *entity: entities {
        entity_update(entity, delta);
    }
}

entity_move_with_keys :: (entity: *Entity) {
    input := context.runtime.input;
    camera := *context.runtime.camera;

    move_forward := entity.front;
    move_forward.y = 0;
    move_forward = normalize(move_forward);

    vel_start := entity.vel;
    entity.vel = {};

    vel: Vector3;

    target_dir: Vector3;
    if input.is_pressed[SDL_SCANCODE_W] {
        vel += move_forward;
        target_dir.z = 1;
    } if input.is_pressed[SDL_SCANCODE_S] {
        vel -= move_forward;
        target_dir.z = -1;
    } if input.is_pressed[SDL_SCANCODE_A] {
        vel -= normalize(cross_product(move_forward, WORLD_UP));
        target_dir.x = -1;
    } if input.is_pressed[SDL_SCANCODE_D] {
        vel += normalize(cross_product(move_forward, WORLD_UP));
        target_dir.x = 1;
    }

    vel = normalize(vel) * entity.s_MOVE_SPEED;

    entity.vel = vel;
    
    // Check animation of fists
    if entity == context.runtime.player {
        // Just started running
        if entity.vel != {} && vel_start == {} {
            context.runtime.run_anim_playing = true;
            context.runtime.run_anim_counter = 0;
        }
    }
}


