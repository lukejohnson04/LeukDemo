
// Scene :: struct {
//     on_ready: (*Scene) = (__self__: *Scene) {};
//     process: (float) = (delta: float) {};
// }

// // Example of it in action
// Test_Scene :: struct {
//     using #as scene: Scene;

//     on_ready = (__self__: *Scene) {
//         self := cast(*Test_Scene) __self__;
//         using self.*;
//         print("We are now ready\n");
//         for 0..63 {
//             self.entities[it].pos = {0, ((it % 8) - 4.0) * 4.0, xx (it / 8) * 4.0};
//         }
//     };

//     process = (delta: float) {
//         // print("Process being called on Test_Scene!\n");
//     };

//     entities: [64] Entity;
// }

// Object_Id :: s32;
