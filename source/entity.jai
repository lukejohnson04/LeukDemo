
Entity :: struct {
    pos: Vector3;
    vel: Vector3;
    front: Vector3 = {1, 0, 0};
    target_dir: Vector3;

    state := Entity_State.STANDING;

    type: Entity_Type;
    item: Entity_Type;

    right_hand: bool;
    punched: bool;
    aggravated: bool;
    punch_dir: Vector3;
    timer: float64;

    frame: s32;
    has_already_been_updated_this_frame: bool;

    ragdoll := false;

    hp := 5;
    // Stats
    s_MOVE_SPEED := 1.75;
    s_HITBOX_RADIUS := 0.2;
    s_THROW_STRENGTH := 15.0;
    s_DAMAGE_INFLICTED_WHEN_THROWN := 1;
}

Entity_Type :: enum {
    NONE :: 0;
    GUY;

    FIRST_ITEM;

    BANANA;
    BANANA_PEEL;

    LAST_ITEM;
}

Entity_State :: enum {
    STANDING;
    PUNCHING;
    PUNCHED;
    FLYING;
    ON_GROUND;
    STANDING_UP;
    WINDING_UP_THROW;
    THROWING;
    SLIPPING;
}

is_player :: (entity: *Entity) -> bool {
    return entity == context.runtime.player;
}

is_item :: (entity: *Entity) -> bool {
    return entity.type > .FIRST_ITEM && entity.type < .LAST_ITEM;
}

// Allocate an entity and do whatever first
// time instantiation is necessary
create_entity :: (entities: *[..] Entity) -> *Entity {
    entity := array_add(entities);
    entity.* = {};
    return entity;
}

entity_set_frame :: (entity: *Entity, frame: s32) {
    entity.frame = frame;
}



punch_if_player_and_trying_to :: (entity: *Entity) -> bool {
    if is_player(entity) == false return false;
    if entity.item != .NONE return false;
    lmouse := context.runtime.input.mouse_just_pressed;
    rmouse := context.runtime.input.rmouse_just_pressed;

    if lmouse == false && rmouse == false return false;
    if entity.state != .STANDING {
        return false;
    }
    entity.right_hand = rmouse;
    entity_state(.ENTER, .PUNCHING, entity);

    return true;
}

throw_if_player_and_trying_to :: (entity: *Entity) -> bool {
    if is_player(entity) == false return false;
    if entity.item == .NONE return false;
    
    if context.runtime.input.mouse_just_pressed {
        print("Entity state winding up throw entering!\n");
        entity_state(.ENTER, .WINDING_UP_THROW, entity);
        return true;
    } else if context.runtime.input.rmouse_just_pressed {
        print("Underhand\n");
        throw(entity, context.runtime.camera.front, underhand = true);
        return true;
    }
    return false;
}

throw :: (entity: *Entity, force: Vector3, underhand := false) {
    assert(entity.state == .WINDING_UP_THROW || underhand);

    item := create_entity(*context.runtime.entities);
    item_spawn_offset := normalize(Vector3.{force.x, 0, force.z});
    item.pos = entity.pos + item_spawn_offset * 0.4 + {0, 0.5, 0};
    item.ragdoll = true;
    item.type = entity.item;

    fly(item, force);
    entity.item = .NONE;
    
    entity_state(.ENTER, .THROWING, entity);
}


flag_punched_entities :: (puncher: *Entity, entities: [] Entity) {
    for *entity: entities {
        if puncher == entity continue;
        if got_punched(entity, puncher) {
            entity.punched = true;
            entity.punch_dir = puncher.front;
            // If the player is the one who punched do screenshake
            // if is_player(puncher) {
                // context.runtime.screen_shake_timer = create_timer(0.1, false);
            // }
        }
    }
}

get_punched_if_punched :: (entity: *Entity) -> bool {
    defer entity.punched = false;
    if entity.punched {
        get_punched(entity);
        return true;
    }
    return false;
}

get_hit_by_projectile_if_hit :: (entity: *Entity) -> bool {
    for *projectile: context.runtime.entities {
        if projectile.state != .FLYING {
            continue;
        }
        if got_hit_by_projectile(entity, projectile) {
            projectile_dir := normalize(projectile.vel);
            projectile.vel.x = 0;
            projectile.vel.z = 0;

            get_punched(entity, projectile_dir, projectile.s_DAMAGE_INFLICTED_WHEN_THROWN);
            return true;
        }
    }
    return false;
}


// Helper function
flat :: (a: Vector3) -> Vector3 {
    vec := a;
    vec.y = 0;
    return vec;
}

distance_flat :: (pos: Vector3, pos2: Vector3) -> float {
    comp := pos;
    comp2 := pos2;
    comp.y = 0;
    comp2.y = 0;
    return distance(comp, comp2);
}

get_punched :: (entity: *Entity, punch_dir := Vector3.{}, damage := 1) {
    entity.hp -= damage;
    if entity.hp <= 0 {
        // if entity == context.game_state.player {
        //     on_player_die();
        // }
    }
    dir: Vector3;
    if punch_dir == {} {
        dir = entity.punch_dir;
    } else {
        dir = punch_dir;
    }
    dir = flat(dir);

    if entity.hp <= 0 && is_player(entity) == false {
        entity.ragdoll = true;
    }
    
    if entity.ragdoll {
        entity.hp = 0;
        dir = dir * 1.25 + WORLD_UP * 1.5;
        fly(entity, dir);
    } else {
        entity.vel += dir * 3.0;
        entity_state(.ENTER, .PUNCHED, entity);
    }
}

fly :: (entity: *Entity, dir: Vector3) {
    entity.vel = dir;
    entity_state(.ENTER, .FLYING, entity);
}

slip :: (entity: *Entity) {
    entity.vel = WORLD_UP * 1.0;
    entity_state(.ENTER, .SLIPPING, entity);
}

slip_on_banana_peel_if_slipped :: (entity: *Entity) -> bool {
    for *peel: context.runtime.entities {
        if peel.type != .BANANA_PEEL {
            continue;
        }
        if peel.state != .ON_GROUND {
            continue;
        }
        comp1 := entity.pos;
        comp1.y = 0;
        comp2 := peel.pos;
        comp2.y = 0;
        if distance(comp1, comp2) < 0.15 {
            slip(entity);
            peel.pos.x += 200;
            return true;
        }
    }
    return false;
}


got_punched :: (entity: Entity, puncher: Entity) -> bool {
    // For now, items on the ground can't get punched
    if is_item(*entity) && entity.state == .ON_GROUND {
        return false;
    }
    punch_extent := puncher.pos + puncher.front * 0.5;
    punch_extent.y = 0;
    comp := entity.pos;
    comp.y = 0;
    if distance(comp, punch_extent) < 0.5 {
        return true;
    }
    return false;
}

got_hit_by_projectile :: (entity: *Entity, projectile: *Entity) -> bool {
    comp := entity.pos;
    comp2 := projectile.pos;
    comp.y = 0;
    comp2.y = 0;
    if distance(comp, comp2) < 0.25 {
        return true;
    }
    return false;
}


move_if_player :: (entity: *Entity) {
    if is_player(entity) == false return;
    entity_move_with_keys(entity);
}

Entity_State_Mode :: enum {
    ENTER;
    UPDATE;
}

entity_state :: (mode: Entity_State_Mode, state: Entity_State, entity: *Entity, delta: float64 = 0.0) {
    if mode == .ENTER {
        defer entity.state = state;
        // Don't pass delta if trying to enter.
        // This assert will catch likely bugs where we use the wrong mode
        assert (delta == 0.0);
    }
    if mode == .UPDATE {
        assert (delta != 0.0);
        assert (entity.has_already_been_updated_this_frame == false);
        entity.has_already_been_updated_this_frame = true;
    }

    if entity.state == {

        case .STANDING; {
            if mode == .ENTER {
                entity.vel = {0, 0, 0};
                if is_player(entity) == false {
                    entity.timer = 0;
                    if entity.aggravated {
                        entity.frame = 14;
                    } else {
                        entity.frame = 10;
                    }
                }

            } else if mode == .UPDATE {
                if get_punched_if_punched(entity) {
                    return;
                }
                move_if_player(entity);
                if throw_if_player_and_trying_to(entity) {
                    return;
                }
                if punch_if_player_and_trying_to(entity) {
                    return;
                }
                if get_hit_by_projectile_if_hit(entity) {
                    return;
                }
                if slip_on_banana_peel_if_slipped(entity) {
                    return;
                }

                if is_player(entity) == false {
                    if entity.aggravated {
                        if entity.vel == .{0, 0, 0} {
                            entity.timer = 0;
                        }

                        dest := context.runtime.player.pos;
                        dir_to_dest := flat(dest) - flat(entity.pos);
                        dir_to_dest = normalize(dir_to_dest);
                        new_velocity := dir_to_dest * entity.s_MOVE_SPEED;
                        entity.front = dir_to_dest;

                        PUNCH_RANGE :: 0.7;
                        if distance_flat(entity.pos, dest) < PUNCH_RANGE {
                            entity_state(.ENTER, .PUNCHING, entity);
                            return;
                        }
                        entity.vel = new_velocity;
                    }
                    if entity.vel != .{0, 0, 0} {
                        entity.timer += delta;
                        if entity.timer > 0.15 {
                            base := ifx entity.aggravated then 14 else 10;
                            entity.frame += 1;
                            entity.frame = xx (((entity.frame - base) % 4) + base);
                            entity.timer = 0;
                        }
                    }
                }
            }
        }

        case .PUNCHING; {
            if mode == .ENTER {
                // Zoom effect
                if is_player(entity) {
                    entity.timer = 0;
                    player_punch_camera_zoom_tween();
                    flag_punched_entities(entity, context.runtime.entities);
                } else {
                    // Wind up
                    entity.frame = 0;
                    entity.timer = 0;
                    entity.vel = {0, 0, 0};
                    entity.front = normalize(context.runtime.player.pos - entity.pos);
                }

            } else if mode == .UPDATE {
                if get_punched_if_punched(entity) {
                    return;
                }
                if get_hit_by_projectile_if_hit(entity) {
                    return;
                }

                if is_player(entity) {
                    entity.timer += delta;
                    if entity.timer > 0.2 {
                        entity_state(.ENTER, .STANDING, entity);
                    }
                } else {
                    entity.timer += delta;
                    if entity.frame == 0 && entity.timer > 0.125 {
                        entity.timer = 0;
                        entity.frame = 1;
                        flag_punched_entities(entity, context.runtime.entities);
                    } else if entity.frame == 1 && entity.timer > 0.35 {
                        entity_state(.ENTER, .STANDING, entity);
                    }
                }
            }
        }

        case .PUNCHED; {
            if mode == .ENTER {
                entity.timer = 0;
                if is_player(entity) {
                    head_kick_tween();
                } else {
                    entity.aggravated = true;
                }

            } else if mode == .UPDATE {
                entity.timer += delta;
                if entity.timer >= 0.25 {
                    entity_state(.ENTER, .STANDING, entity);
                }
                if length(flat(entity.vel)) > 0 {
                    if entity.vel.x > 0 {
                        entity.vel.x = max(entity.vel.x - xx delta*2, 0);
                    } else if entity.vel.x < 0 {
                        entity.vel.x = min(entity.vel.x + xx delta*2, 0);
                    }
                    if entity.vel.z > 0 {
                        entity.vel.z = max(entity.vel.z - xx delta*2, 0);
                    } else if entity.vel.z < 0 {
                        entity.vel.z = min(entity.vel.z + xx delta*2, 0);
                    }
                }
            }
        }

        case .FLYING; {
            if mode == .ENTER {

            } else if mode == .UPDATE {
                if is_on_ground(entity) && entity.vel == {} {
                    entity_state(.ENTER, .ON_GROUND, entity);
                }
            }
        }

        case .ON_GROUND; {
            if mode == .ENTER {
                entity.vel = {};
                entity.pos.y = -1;
                entity.timer = 0;

            } else if mode == .UPDATE {
                if is_item(entity) {
                    return;
                }

                entity.timer += delta;
                if entity.timer > 1.0 {
                    entity_state(.ENTER, .STANDING_UP, entity);
                } else if get_punched_if_punched(entity) {
                    return;
                }
            }
        }

        case .STANDING_UP; {
            if mode == .ENTER {
                entity.hp = 1;
                entity.timer = 0;

            } else if mode == .UPDATE {
                entity.timer += delta;

                if entity.timer > 1.0 {
                    entity_state(.ENTER, .STANDING, entity);
                } else if get_punched_if_punched(entity) {
                    return;
                } else if get_hit_by_projectile_if_hit(entity) {
                    return;
                }
            }
        }

        case .WINDING_UP_THROW; {
            if mode == .ENTER {
                entity.timer = 0;
                print("Enter wind up\n");
            
            } else if mode == .UPDATE {

                entity.timer += delta;
                move_if_player(entity);
                if context.runtime.input.mouse_just_released {
                    print("Just released!\n");
                    // Min vel
                    min_vel: Vector3 = entity.front * 1.0 + WORLD_UP * 0.1;
                    max_vel: Vector3 = entity.front * entity.s_THROW_STRENGTH + WORLD_UP * 0.25;
                    vel: Vector3;

                    min_throw_threshold := 0.05;
                    if entity.timer < min_throw_threshold {
                        vel = min_vel;
                    } else {
                        entity.timer = min(entity.timer, 1.0);
                        max_charge_time := 1.0;
                        t := ((entity.timer - min_throw_threshold) / (max_charge_time - min_throw_threshold));
                        t = min(t, 1.0);
                        vel = lerp(min_vel, max_vel, xx t);
                    }
                    throw(entity, vel);
                }
            }
        }

        case .THROWING; {
            if mode == .ENTER {
                entity.timer = 0;
                if is_player(entity) {
                    player_punch_camera_zoom_tween();
                }

            } else if mode == .UPDATE {
                move_if_player(entity);
                entity.timer += delta;
                if entity.timer > 0.6 {
                    entity_state(.ENTER, .STANDING, entity);
                }
            }
        }

        case .SLIPPING; {
            if mode == .ENTER {

            } else if mode == .UPDATE {
                if entity.pos.y <= -1 && entity.vel.y <= 0 {
                    entity_state(.ENTER, .ON_GROUND, entity);
                }
            }
        }
    }
}

player_punch_camera_zoom_tween :: () {
    offset := *context.runtime.player_punch_camera_zoom_offset;
    first := create_tween(offset, 0.0, 0.6, 0.015);
    second := create_tween(offset, 0.6, 0.0, 0.15);
    add_tween(first.handle, second.handle, context.runtime.tweens);

}


GRAVITY :: 5.0;

land_entity :: (entity: *Entity) {
    entity.vel = {};
    entity.pos.y = -1;
    print("On ground now\n");
    // Entities can have different triggers that happen on landing depending on their type
}

is_on_ground :: (entity: *Entity) -> bool {
    return entity.pos.y <= -1;
}

entity_update_physics :: (entity: *Entity, delta: float64) {
    if is_item(entity) {
        print("Is item. State: %\n", entity.state);
    }
    // Gravity
    in_air_at_start := !is_on_ground(entity);
    if in_air_at_start {
        entity.vel.y -= xx (GRAVITY * delta);
    }


    entity.pos += entity.vel * delta;

    // Suddenly landed
    if in_air_at_start && is_on_ground(entity) {
        land_entity(entity);
        print("Landed.\n");
    }
}

// Called once per frame
update_entities :: (entities: [] Entity, delta: float64) {
    if delta == 0.0 return;

    for *entity: entities {
        entity.has_already_been_updated_this_frame = false;
        entity_state(.UPDATE, entity.state, entity, delta);
    }
    // Physics step
    for *entity: entities {
        entity_update_physics(entity, delta);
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


