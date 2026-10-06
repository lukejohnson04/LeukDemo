
entity_move_with_keys :: (entity: *Entity, delta: float64) {
    input := context.game_state.input;
    camera := *context.game_state.camera;

    move_forward := entity.front;
    move_forward.y = 0;
    move_forward = normalize(move_forward);

    vel_start := entity.vel;
    entity.vel = {};

    vel: Vector3;

    if input.is_pressed[SDL_SCANCODE_W] {
        vel += move_forward;
        entity.target_dir.z = 1;
    } if input.is_pressed[SDL_SCANCODE_S] {
        vel -= move_forward;
        entity.target_dir.z = -1;
    } if input.is_pressed[SDL_SCANCODE_A] {
        vel -= normalize(cross_product(move_forward, WORLD_UP));
        entity.target_dir.x = -1;
    } if input.is_pressed[SDL_SCANCODE_D] {
        vel += normalize(cross_product(move_forward, WORLD_UP));
        entity.target_dir.x = 1;
    }

    vel = normalize(vel) * PLAYER_MOVE_SPEED;

    entity.vel = vel;
    entity_update(entity, delta);
}

PLAYER_MOVE_SPEED :: 2.5;
HITBOX_RADIUS :: 0.2;
