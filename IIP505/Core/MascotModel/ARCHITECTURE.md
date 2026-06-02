# Mascot 3D — Kiến trúc & các thư viện

Tài liệu giải thích **các thư viện làm việc với model 3D mascot dùng để làm gì** và chúng phối hợp ra sao trong feature mascot (`IIP505/Core/MascotModel/`).

File model: `Resources/mascot_arkit8.glb` (cùng asset mà web app `english.phungtrung.com` dùng).

---

## TL;DR (tóm một câu)

> **GLTFKit2** mở file `.glb` rồi giao lại cho **SceneKit**. **SceneKit** là engine vẽ và là nơi code xoay **xương** (qua **simd**) để mascot thở/cử động, và đẩy **blendshape** để mặt biểu cảm + khẩu hình. **AVFoundation** cấp nhịp audio cho **LipSyncDriver** tính ra hình miệng theo từng từ. **SwiftUI/Combine** chỉ là keo dán nhúng tất cả vào màn hình.

Điểm mấu chốt: thứ project **thật sự** phụ thuộc nặng là **SceneKit của Apple**, còn **GLTFKit2 chỉ là cánh cửa vào** (dùng đúng vài dòng lúc load).

---

## Bức tranh tổng thể: ai làm gì

Chia thành **2 nhóm** rất khác nhau về vai trò:

| Lib | Là gì | Làm việc với mascot ở chỗ nào | Dùng bao lâu |
|---|---|---|---|
| **GLTFKit2** (bên thứ 3, ít sao) | Trình **đọc file** `.glb` | Chỉ ở **bước mở file** lúc khởi tạo | ~1 lần duy nhất, vài dòng |
| **SceneKit** (Apple, built-in) | **Engine 3D** thật sự (render, bone, blendshape) | **Mọi thứ còn lại** — hiển thị + cử động mỗi frame | Liên tục, ~74KB code |
| **simd** (Apple, built-in) | Toán vector/quaternion | Tính góc xoay xương | Mỗi frame |
| **Combine / SwiftUI** | Cầu nối observe + nhúng vào UI | Đẩy view ra màn hình, observe controller | Liên tục |
| **AVFoundation** (qua `AudioPlayer`) | Phát audio + đo biên độ | Cấp "nhịp thời gian" cho lipsync | Khi nói |

> **GLTFKit2 KHÔNG phải engine 3D.** Nó chỉ là cái "đầu đọc". Engine thật là **SceneKit của Apple**. Đây là lý do phụ thuộc vào lib bên thứ 3 rất *nông*.

### Sơ đồ vai trò từng lib

```
        ┌─────────────────────── BÊN THỨ 3 (ít sao) ───────────────────────┐
        │                          GLTFKit2                                  │
        │                   "đầu đọc file" — dùng 1 LẦN                       │
        └───────────────────────────────┬───────────────────────────────────┘
                                         │ chuyển GLB → SceneKit rồi BIẾN MẤT
                                         ▼
   ╔══════════════════════════════ APPLE (built-in) ═══════════════════════════╗
   ║                                                                            ║
   ║   SceneKit  ◄── engine 3D thật: render + bones + blendshapes (74KB code)   ║
   ║      ▲                                                                     ║
   ║      │ simd (toán quaternion xoay xương)                                   ║
   ║      │ AVFoundation (nhịp audio cho lipsync)                               ║
   ║      │ SwiftUI / Combine (keo dán, nhúng ra màn hình)                      ║
   ╚════════════════════════════════════════════════════════════════════════════╝
```

---

## Vì sao cần GLTFKit2?

File mascot là `mascot_arkit8.glb`. Định dạng **GLB/glTF** là chuẩn web/Blender — nhưng **Apple cố tình không cho SceneKit/RealityKit đọc `.glb`** (Apple chỉ chơi USDZ). Vậy cần một "phiên dịch viên" để chuyển GLB → đối tượng SceneKit hiểu được.

Đó là **toàn bộ** nhiệm vụ của GLTFKit2, gói gọn trong đoạn này (`MascotGLBController.swift:352-369`):

```swift
GLTFAsset.load(with: url, ...) { ... asset ... in        // 1. đọc file .glb
    let source = GLTFSCNSceneSource(asset: asset)         // 2. chuyển sang SceneKit
    self.installLoaded(source: source)                    // 3. lấy ra SCNScene → xong việc
}
```

Sau dòng `source.defaultScene`, GLTFKit2 **biến mất khỏi cuộc chơi**. Từ đây chỉ còn `SCNScene`, `SCNNode`, `SCNMorpher` — toàn đồ Apple.

> **Hệ quả về rủi ro:** nếu GLTFKit2 ngừng maintain/hỏng, bạn **không cần viết lại 74KB controller** — chỉ cần thay đúng vài dòng load này (vd convert sẵn GLB → `.scn`/`.usdz` offline rồi bundle vào).

---

## SceneKit làm gì — phần "linh hồn" của mascot

Sau khi load xong, model 3D trong SceneKit là một **cây node** (`SCNNode`): thân, đầu, tay, chân, ngón... Mỗi bộ phận cử động được nhờ 2 cơ chế của SceneKit:

### 1. Xương (bones) — để cử động cơ thể
- Mỗi xương là một `SCNNode`. `discoverBones()` đi tìm và giữ tham chiếu tới các xương quan trọng: `spine01/02`, `pelvis`, `head`, `lUpperarm`, ngón tay...
- Cử động = xoay node bằng `bone.simdOrientation = q * rest(bone)` (`q` là quaternion từ thư viện **simd**). Đây là phần "thở", "đung đưa hông", "vẫy tay", "tư thế tay nghỉ" — code thủ công ghi góc xoay mỗi frame.

### 2. Blendshape / Morpher — để biểu cảm khuôn mặt + KHẨU HÌNH (lipsync)
- `SCNMorpher` của SceneKit cho phép "trộn" nhiều biến dạng mặt (miệng chữ A, O, mỉm cười...). `discoverMorphers()` tìm các node mặt có morpher và map tên ARKit blendshape → chỉ số.
- Comment ở `MascotGLBView.swift:8-12` giải thích lý do **không dùng RealityKit**: RealityKit gộp nhiều mesh blendshape làm một nên không lái khẩu hình được; SceneKit giữ morpher theo **từng mesh** (giống Three.js trên web) → mới làm lipsync được. Đây là **lý do kỹ thuật cốt lõi** của cả kiến trúc này.

---

## Vòng lặp mỗi frame — nơi mọi thứ "sống dậy"

`MascotGLBView` tạo một `SCNView` và đặt `controller` làm **delegate render**. SceneKit gọi lại controller **~60 lần/giây** (`renderer(_:updateAtTime:)` → `tick()`). Mỗi nhịp tick:

- **Idle**: ghi góc xoay cho spine/pelvis/foot → mascot thở, lắc lư tự nhiên.
- **Lipsync**: đọc `controller.visemeWeights` rồi ghi vào morpher mặt → miệng mấp máy.

`MascotLipSyncDriver` là **bộ não khẩu hình**:
- Nghe `audioPlayer.playbackProgress` (từ **AVFoundation**) để biết audio đang phát tới giây nào.
- Tách câu text thành từ → tra `CMUDictionary` ra phoneme → quy thành **viseme** (hình miệng).
- Dùng `VisemeSpring` làm mượt rồi gán `controller.visemeWeights`. Frame tiếp theo, `tick()` đẩy giá trị đó vào `SCNMorpher`.
- Có cả **fallback tự chạy timer** nếu audio không cấp nhịp (vd TTS hệ thống) → miệng vẫn mấp máy.

---

## Sơ đồ luồng dữ liệu

### Luồng LOAD — chạy 1 lần lúc mở mascot

```
 mascot_arkit8.glb  (file trong bundle)
        │
        ▼
 ┌──────────────────────┐
 │ GLTFAsset.load(...)  │  ◄── GLTFKit2  (chạy nền, background thread)
 └──────────┬───────────┘
            ▼
 ┌──────────────────────────┐
 │ GLTFSCNSceneSource(asset)│  ◄── GLTFKit2 phiên dịch GLB → SceneKit
 └──────────┬───────────────┘
            ▼  source.defaultScene   ← TỪ ĐÂY GLTFKit2 HẾT NHIỆM VỤ
 ┌────────────────────────────────────────────────┐
 │ installLoaded()        (SceneKit thuần)         │
 │   • discoverBones()    → tìm spine/head/tay/... │
 │   • discoverMorphers() → tìm mesh mặt + khẩu hình│
 │   • addLights / camera / IBL                    │
 │   • stopAllAnimations  → tắt anim GLB bám sẵn   │
 │   • captureRestPoses() → ghi nhớ tư thế gốc     │
 └────────────────────┬───────────────────────────┘
                      ▼
              SCNScene sẵn sàng  →  gắn vào SCNView
```

### Luồng RUNTIME — lặp ~60 lần/giây (phần "sống")

```
   AUDIO (khi mascot nói)                         CƠ THỂ (luôn luôn)
 ┌─────────────────────────┐
 │ AVFoundation AudioPlayer│
 │  • playbackProgress ────┼──┐
 │  • liveAmplitude ───────┼┐ │
 └─────────────────────────┘│ │
                            │ │  "audio đang ở giây thứ mấy"
                            ▼ ▼
                ┌────────────────────────────┐
                │   MascotLipSyncDriver       │  "bộ não khẩu hình"
                │  text → CMUDictionary       │
                │     → phoneme → viseme      │
                │     → VisemeSpring (mượt)   │
                └─────────────┬───────────────┘
                              │ ghi controller.visemeWeights
                              ▼
   ╔══════════════════════════════════════════════════════════════════╗
   ║  SceneKit gọi delegate mỗi frame:  renderer(_:updateAtTime:)       ║
   ║                       │                                            ║
   ║                       ▼  tick(time:)                               ║
   ║      ┌────────────────────────────┬─────────────────────────────┐ ║
   ║      ▼ MẶT                          ▼ THÂN/TAY                    ║ ║
   ║  visemeWeights → SCNMorpher    simd quaternion → SCNNode          ║ ║
   ║  (miệng mấp máy, biểu cảm)     .simdOrientation                   ║ ║
   ║                                (thở, lắc hông, vẫy tay, ngón tay) ║ ║
   ║      └────────────────────────────┴─────────────────────────────┘ ║
   ║                       │                                            ║
   ║                       ▼   SceneKit render                          ║
   ╚═══════════════════════│════════════════════════════════════════════╝
                           ▼
                    SCNView (UIViewRepresentable)
                           ▼
                  MascotGLBView trong SwiftUI  →  màn hình
```

### Đọc sơ đồ trong 10 giây
- **Cột trái (audio)** chỉ chạy khi mascot nói; **cột phải (thân/tay)** chạy mọi lúc.
- **GLTFKit2** chỉ xuất hiện ở luồng LOAD, tuyệt nhiên không có ở luồng RUNTIME → bằng chứng trực quan rằng phụ thuộc bên thứ 3 rất nông.
- **SceneKit** là cái khung `╔═╗` bao trùm mọi thứ runtime → đây mới là nền tảng project dựa vào.

---

## Các file chính trong feature

| File | Vai trò |
|---|---|
| `MascotGLBView.swift` | `UIViewRepresentable` bọc `SCNView`, gắn controller làm render delegate, nhúng vào SwiftUI |
| `MascotGLBController.swift` | Trái tim: load GLB, discover bones/morphers, vòng lặp `tick()` mỗi frame (idle + lipsync + gesture) |
| `MascotLipsyncDriver.swift` | Bộ não khẩu hình: audio → từ → phoneme → viseme weights |
| `Viseme.swift` / `VisemeSpring.swift` | Định nghĩa hình miệng (viseme) và bộ làm mượt chuyển động miệng |
| `CMUDictionary.swift` | Từ điển phát âm: từ → phoneme (ARPABET) |
| `LipSyncTuning.swift` | Tham số tinh chỉnh (lookahead, khoảng lặng trước từ...) |
| `AmbientImageColor.swift` | Hỗ trợ image-based lighting (IBL) cho scene |
| `Resources/mascot_arkit8.glb` | Model 3D |
| `Resources/mascot_env.hdr` | HDR environment map cho ánh sáng |

---

## Lưu ý về lâu dài (rủi ro)

- **Rủi ro thật sự không nằm ở GLTFKit2** (phụ thuộc nông, dễ thay) mà ở **SceneKit** — Apple đã tuyên bố **deprecate SceneKit** (WWDC 2024), đẩy sang RealityKit. Toàn bộ ~74KB controller bám vào SceneKit nên đây là khoản nợ kỹ thuật đáng theo dõi.
- Nếu cần **bỏ dependency bên thứ 3**: pre-convert `mascot_arkit8.glb` → `.scn`/`.usdz` **một lần lúc build**, bundle file đã convert, xoá GLTFKit2. **Điều kiện tiên quyết:** verify blendshape morph targets + bone names sống sót qua convert (chỗ hay vỡ nhất, đúng phần lipsync).
- Nếu giữ GLTFKit2: cân nhắc **vendor/fork + pin version** để không bị động khi upstream im lặng.
