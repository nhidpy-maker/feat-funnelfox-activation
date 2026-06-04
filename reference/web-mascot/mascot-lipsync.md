# Pipeline lip-sync của Mascot (phần đắt giá)

Một hệ lip-sync **hoàn toàn deterministic, chạy client-side, không phụ thuộc audio-timing**: từ một
chuỗi reply, suy ra một track viseme theo từng từ, rồi phát nó theo đồng hồ của audio TTS với
một spring smoother critically-damped. Không cần forced alignment ở mức phoneme, không cần timestamp
từ server — chỉ cần thứ tự từ, CMU dictionary và quy luật phonotactics tiếng Anh.

Đây là một **bản port TypeScript từ prototype iOS `Viseme.swift` / `VisemeSpring.swift` /
`LipSyncTuning.swift`** (header src ghi vậy). Spec production iOS nói lip-sync nằm trong
hạ tầng dùng chung `Core/MascotModel` — **đây là một bản hiện thực tham khảo hoạt động được của nó.**

## Các giai đoạn pipeline

```
reply text
  → tách thành từ (bỏ dấu câu)                              (api/chat buildSchedule)
  → CMU dict lookup → ARPABET phonemes (OOV → heuristic chữ cái)
  → coarticulatedVisemes(phonemes) → TimedViseme[]           (lib/coart.ts)
  → WordScheduleEntry { word, startFrac, entries[] }         mỗi từ, lát thời gian đều nhau
  → [client] vòng rAF duyệt schedule theo audio.currentTime  (page.tsx startVisemeDriver)
  → addWeights(visemeWeights(picked), coartBlend) → target
  → VisemeSpring.update(target, dt) → 13 trọng số blendshape  (lib/visemeSpring.ts)
  → Mascot áp trọng số vào morph target mỗi frame
```

## 1. Tập viseme (`lib/viseme.ts`)

15 viseme (`silence`, `bilabial`, `labiodental`, `dental`, `alveolar`, `velar`,
`postalveolar`, `sibilant`, `lateral`, `approximant`, `openVowel`, `midVowel`, `frontVowel`,
`roundedMid`, `roundedHigh`) ánh xạ lên **13 ARKit mouth blendshape** (`jawOpen`,
`mouthClose`, `mouthSmile`, `mouthFunnel`, `mouthPucker`, `mouthShrugUpper`, `mouthLowerDown`,
`mouthUpperUp`, `mouthStretch`, `mouthDimple`, `mouthPress`, `mouthRollLower`, `mouthRollUpper`).

- `visemeWeights(v)` — công thức blendshape đỉnh cho mỗi viseme (src: `viseme.ts:112`). VD:
  `bilabial` = `mouthClose 0.60 + mouthPress 0.25 + roll 0.10/0.10` (môi mím lại);
  `roundedHigh` = `mouthFunnel 0.55 + mouthPucker 0.50` ("oo").
- `durationWeight(v)` — một viseme thường giữ bao lâu (src: `viseme.ts:148`). Nguyên âm 1.0;
  stop (bilabial/velar) 0.30–0.35; fricative 0.45; liquid 0.50. Quyết định cách phân bổ thời gian.
- `lipShape(w)` — lọc ra các shape *chỉ ở môi* (smile/funnel/pucker/stretch), dùng cho
  blend coarticulation để một phụ âm mượn độ tròn môi của *nguyên âm kế tiếp* mà không lấy phần hàm.
- `addWeights` (tổng có clamp), `scaleWeights`, `l2Distance` (dùng ở bước merge).

## 2. ARPABET → viseme + coarticulation (`lib/coart.ts`)

Port của `ARPABETPhonemes.coarticulatedVisemes`. Hằng số tuning ở đầu file (src: `coart.ts:11`):
`COART_STRENGTH 0.40`, `CLUSTER_DURATION_WEIGHT 0.50`, `ESTIMATED_SEC_PER_PHONEME 0.10`,
`MIN_VISEME_SEC 0.050`.

Phần ngôn ngữ học khéo léo, theo thứ tự:

1. **Quy tắc flap** (src: `coart.ts:89`) — bỏ một `T`/`D` nằm giữa hai nguyên âm ("butter" kiểu Mỹ →
   flap không phải là một closure nhìn thấy được). Cải thiện độ tự nhiên ở stop xen giữa nguyên âm.
2. **Tách diphthong** (src: `coart.ts:50`) — `AY/AW/OW/OY/EY` mỗi cái nở thành **hai** viseme
   với tỉ lệ trọng số kiểu 55/45 (VD `OW → roundedMid .55 + roundedHigh .45`), để miệng
   *di chuyển xuyên qua* glide thay vì giữ một shape.
3. **Nguyên âm bị giảm trọng âm** — `AH0/IH0/ER0` (kiểu schwa) gộp về `midVowel` (src: `coart.ts:81`).
4. **Gộp cluster** (src: `coart.ts:118`) — hai viseme phụ âm liền nhau merge thành một,
   chọn thành phần **trội về thị giác** theo danh sách ưu tiên `[bilabial, labiodental,
   sibilant, postalveolar]` (các shape người xem thật sự để ý), với nửa thời lượng.
5. **Coarticulation** (src: `coart.ts:139`) — một phụ âm ngay trước nguyên âm mượn
   `COART_STRENGTH × lipShape(nextVowel)` (làm tròn môi đón trước — "you" trong "Sue"
   tròn môi trong lúc phát /s/).
6. **Clamp tối thiểu nhìn thấy được** (src: `coart.ts:154`) — nếu lát thời gian của một viseme
   tụt dưới `MIN_VISEME_SEC`, merge nó vào **láng giềng gần nhất theo `l2Distance`** của
   công thức blendshape (merge vào cái trông giống nhất, để merge không lộ). Lặp đi lặp lại.
7. Output: `TimedViseme[]` với `durationFraction` chuẩn hóa để tổng = 1 trên cả từ, cộng
   với `coartBlend` của từng viseme.

Fallback OOV: `dominantVisemeForWord(word)` (src: `coart.ts:225`) — khi CMU không có entry,
chọn một viseme trội từ chính tả (bảng digraph `ee→frontVowel`, `oo→roundedHigh`,
… rồi nguyên âm đơn, rồi fallback theo phụ âm đầu). Thô nhưng giữ miệng cử động.

## 3. Bộ nạp CMU dictionary (`lib/cmudict.ts`)

Chỉ server-side (dùng `fs`). Đọc `server/cmudict.txt` một lần, cache một
`Map<word, phonemes[]>`. Bỏ hậu tố biến thể `WORD(2)` (giữ cách phát âm đầu tiên),
viết thường, bỏ ký tự không thuộc `[a-z']`. ~134k từ, ~3.5 MB — **không ship xuống client**;
schedule được tính server-side trong `/api/chat` để dict ở lại trên server. (Vercel
tự bundle `server/cmudict.txt` vào function — ghi chú trong README.)

## 4. Word schedule (`api/chat/route.ts` `buildSchedule`)

```
words = text.toLowerCase().split(/[\s\p{P}]+/u).filter(...)
mỗi từ → { word, startFrac: i/words.length, entries: coarticulatedVisemes(phonemes) }
```

**Mô hình timing ngây thơ nhưng thực dụng:** các từ được dàn **đều** trên audio
(`startFrac = i / N`). *Không* có thời lượng thật theo từng từ — nó giả định TTS nói với
tốc độ từ gần như không đổi. Trong một từ, các viseme chia nhỏ slot đó theo `durationFraction`.
Đây là điểm đánh đổi độ chính xác lớn nhất và là chỗ hiển nhiên để cắm một forced-aligner thật.

## 5. Vòng driver (`app/page.tsx` `startVisemeDriver`, src:196)

Một vòng `requestAnimationFrame` (không phải audio event) mà mỗi frame:

- `dt = min((now-last)/1000, 0.1)` — clamp dt để một lần kẹt do chuyển tab không làm spring nổ.
- thời gian đã trôi: ưu tiên `audio.currentTime`; **fall back về wallclock** nếu nó không finite/>0.
- duration: ưu tiên `audio.duration`; fallback về `max(1, words×0.4 s)`; sàn 1 s.
  > **Gotcha mobile Safari (ghi chú trong code, src: page.tsx:202-209):** iOS Safari trả về
  > `Infinity`/`NaN` cho `audio.duration` cho đến khi buffer xong, làm hỏng `frac = t/dur` và
  > **khóa miệng há ra** (open-vowel) ở phone đầu tiên. Chuỗi finite-check + fallback
  > sửa được. Đáng giữ cho bất kỳ bản port web nào.
- `LOOKAHEAD_SEC = 0.08` (src: page.tsx:44) — lấy mẫu schedule sớm 80 ms *trước* audio, để
  spring có thời gian dịch hàm trước khi âm thanh tới (lip-sync đọc "sớm", không trễ).
- duyệt schedule: tìm từ hiện tại theo `startFrac ≤ frac`, rồi viseme đang active trong từ
  bằng cách cộng dồn `durationFraction`; `target = addWeights(visemeWeights(picked),
  picked.coartBlend)`.
- `springRef.update(target, dt)`; ghi `weightsRef.current` (Mascot đọc ref này).
- khi audio kết thúc/tạm dừng → đưa nhẹ về `silence()`.

## 6. Spring smoother critically-damped (`lib/visemeSpring.ts`)

**SmoothDamp** theo từng blendshape (công thức Game Programming Gems 4, src: `visemeSpring.ts:17`) —
không overshoot, độc lập frame-rate. Mỗi nhóm shape có hằng số thời gian `tau` riêng từ
`LipSyncTuning.swift` (src: `visemeSpring.ts:9`): hàm nhanh nhất (`0.050`), tròn môi chậm nhất
(`0.110`), corners/vertical/detail/roll ở giữa. **Snap shortcut:** nếu `dt > 0.1 s`
(một lần kẹt), nhảy thẳng tới target với vận tốc bằng 0 thay vì tích phân (src:
`visemeSpring.ts:41`). Chi tiết tau theo từng shape này là thứ khiến miệng cảm giác hữu cơ chứ
không cao su — hàm snap, môi tròn lại lười biếng.

## Vì sao đáng được promote

- Deterministic, chạy được offline, **không phụ thuộc timing phoneme từ server** — hoạt động với
  bất kỳ TTS nào trả về audio URL.
- Toàn bộ chỉ ~700 dòng logic TS/Swift thuần, đã cross-platform (bản port TS +
  bản gốc Swift cùng tồn tại).
- Tuning spring theo từng shape + lookahead + fallback duration cho mobile Safari là kiểu chi tiết
  mất nhiều ngày mới tìm lại được.

Xem `CONFLICTS.md` → cách tiếp cận này khác với cách production hiện đang time lip-sync
(production stream audioUrl `tts_ready` qua SSE; nguồn timing cho viseme chưa được xác nhận).
