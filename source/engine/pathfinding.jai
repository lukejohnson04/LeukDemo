
Path :: struct {
    nodes: [..] Vector3;
    circuit := true;
}

Path_Props :: struct {
    path: *Path;
    index := 0;
}

pop_path_node :: (props: *Path_Props) {
    assert (props.path != null);
    props.index += 1;
    if props.index >= props.path.nodes.count {
        if props.path.circuit {
            props.index = 0;
        } else {
            props.path = null;
            props.index = 0;
        }
    }
}

get_next_node_in_path :: (props: Path_Props) -> Vector3 {
    assert (props.path != null);
    return props.path.nodes[props.index];
}


Path_Node :: struct {
    pos: Vector2;
    neighbors: [8] *Path_Node;
    f, g, h: float;
    parent: *Path_Node;

    DIRECTIONS :: Vector2.[.{-1, 0}, .{1, 0}, .{0, -1}, .{0, 1}, .{-1, -1}, .{1, -1}, .{-1, 1}, .{1, 1}];
}

get_path_node :: (pos: Vector2, nodes: [] Path_Node) -> *Path_Node {
    for *node: nodes {
        if node.pos == pos {
            return node;
        }
    }
    return null;
}

get_path_node :: (pos: Vector2, nodes: [] *Path_Node) -> *Path_Node {
    for node: nodes {
        if node.pos == pos {
            return node;
        }
    }
    return null;
}

can_go_to_node :: (pos: Vector2, dir: Vector2) -> bool {
    pos_vec3 := Vector3.{pos.x, 0, pos.y};
    pos2_vec3 := Vector3.{pos.x + dir.x, 0, pos.y + dir.y};
    return line_of_sight(pos_vec3, pos2_vec3);
}

generate_path_tree :: (start_pos: Vector2) -> *Path_Node {
    using context.game_state;
    unexplored_node_stack: Stack(*Path_Node, MAX_SIZE = 1024);

    start_node := array_add(*pathfinding_nodes);
    start_node.* = {};
    start_node.pos = start_pos;

    stack_push(*unexplored_node_stack, start_node);

    // Precondition: nodes in unexplored node stack exist
    // in pathfinding_nodes, and have already been checked
    // to not have duplicates
    while stack_is_empty(*unexplored_node_stack) == false {
        top := stack_pop(*unexplored_node_stack);
        for dir_index: 0..Path_Node.DIRECTIONS.count-1 {
            dir := Path_Node.DIRECTIONS[dir_index];
            // Check if there's a wall in the way
            if can_go_to_node(top.pos, dir) == false {
                top.neighbors[dir_index] = null;
                continue;
            }
            // Check if neighbor has already been generated and generate it if it hasn't been
            neighbor_pos := top.pos + dir;
            neighbor := get_path_node(neighbor_pos, pathfinding_nodes);
            if neighbor == null {
                // Generate neighbor
                neighbor = array_add(*pathfinding_nodes);
                neighbor.* = {};
                neighbor.pos = neighbor_pos;
                stack_push(*unexplored_node_stack, neighbor);
            }
            top.neighbors[dir_index] = neighbor;
        }
    }

    return start_node;
}

// This just caused me the most hair pulling bug I have ever experienced.
// I was doing pointer arithmetic, and it kept crashing for some reason.
// I was making it so the neighbor pointers would be copied over properly,
// By subtracting the data pointer of the copy array and adding the data
// pointer of the new array. I was losing my mind why it wasn't working
// and I finally printed out the values of given neighbors and of
// the copy array and realized THE STACK WENT DOWN!!! I never thought
// this type of bug would catch up to me but here we are. This
// code will totally break cross platform so it must be fixed.
// It's also awful and ugly. Oh well.
// TODO: Fix this
copy_path_tree :: (pathfinding_nodes: *[] Path_Node, copy_nodes: [] Path_Node) {
    pathfinding_nodes.count = copy_nodes.count;
    memcpy(pathfinding_nodes.data, copy_nodes.data, size_of(Path_Node) * copy_nodes.count);

    for node_num: 0..pathfinding_nodes.count-1 {
        node := *(pathfinding_nodes.*[node_num]);
        for neighbor_num: 0..Path_Node.DIRECTIONS.count-1 {
            if node.neighbors[neighbor_num] == null continue;

            index := (cast(u64) node.neighbors[neighbor_num] - cast(u64) copy_nodes.data) / size_of(Path_Node);

            node.neighbors[neighbor_num] = xx (cast(u64) pathfinding_nodes.data + cast(u64) (index * size_of(Path_Node)));
            assert(node.neighbors[neighbor_num] >= pathfinding_nodes.data && node.neighbors[neighbor_num] < pathfinding_nodes.data + 1024 * size_of(Path_Node));
        }
    }
}

path_generate :: (start: Vector3, end: Vector3) -> *Path {
    start_vec2 := Vector2.{start.x, start.z};
    end_vec2 := Vector2.{end.x, end.z};
    return path_generate(start_vec2, end_vec2);
}

path_generate :: (_start: Vector2, _end: Vector2) -> *Path {
    pathfinding_nodes: [..] Path_Node;
    pathfinding_nodes.allocator = temp;
    array_reserve(*pathfinding_nodes, 1024);
    copy_path_tree(*pathfinding_nodes, context.game_state.pathfinding_nodes);

    unexplored_nodes: [..] *Path_Node;
    explored_nodes: [..] *Path_Node;
    unexplored_nodes.allocator = temp;
    explored_nodes.allocator = temp;
    array_reserve(*unexplored_nodes, 1024);
    array_reserve(*explored_nodes, 1024);
    path_end: *Path_Node;

    start := _start;
    end := _end;
    start.x = floor(start.x) + 0.5;
    start.y = floor(start.y) + 0.5;
    end.x = floor(end.x) + 0.5;
    end.y = floor(end.y) + 0.5;

    on_explore :: (node: *Path_Node, end: Vector2, g: float, parent: *Path_Node) {
        node.h = distance_between(node.pos, end);
        node.g = g;
        node.f = node.g + node.h;
        node.parent = parent;
    }

    head := get_path_node(start, pathfinding_nodes);
    if head == null {
        // print("Error! Start node % does not exist", start);
        return null;
    }

    on_explore(head, end, 0, null);
    array_add(*unexplored_nodes, head);

    pop_best_so_far :: (unexplored_nodes: *[] *Path_Node) -> *Path_Node {
        lowest_f := -1.0;
        lowest_f_index := -1;
        for node: unexplored_nodes.* {
            if node.f < lowest_f || lowest_f_index == -1 {
                lowest_f = node.f;
                lowest_f_index = it_index;
            }
        }
        ptr := (unexplored_nodes.*)[lowest_f_index];
        array_unordered_remove_by_index(unexplored_nodes, lowest_f_index);
        return ptr;
    }

    while unexplored_nodes.count > 0 {
        node := pop_best_so_far(*unexplored_nodes);
        array_add(*explored_nodes, node);
        if node.pos == end {
            path_end = node;
            break;
        }
        // iterate through neighbors
        for neighbor: node.neighbors {
            if neighbor == null {
                continue;
            }
            dist := distance_flat({node.pos.x, 0, node.pos.y}, {neighbor.pos.x, 0, neighbor.pos.y});

            exists_in_closed := get_path_node(neighbor.pos, explored_nodes);
            if exists_in_closed {
                continue;
            }
            exists_in_open := get_path_node(neighbor.pos, unexplored_nodes);
            new_g := node.g + dist;

            if exists_in_open == null {
                on_explore(neighbor, end, new_g, node);
                array_add(*unexplored_nodes, neighbor);
            } else if new_g < exists_in_open.g {
                exists_in_open.* = neighbor.*;
            }
        }
    }
    if path_end != null {
        path := add_to_array(*context.game_state.paths);
        path.* = {};
        path.circuit = false;

        iter := path_end;
        reverse_array: [..] Vector3;
        reverse_array.allocator = temp;

        while iter {
            pos := Vector3.{iter.pos.x, 0, iter.pos.y};
            array_add(*reverse_array, pos);
            iter = iter.parent;
        }
        for < reverse_array {
            array_add(*path.nodes, it);
        }
        return path;
    }
    // Path not possible
    return null;
}

