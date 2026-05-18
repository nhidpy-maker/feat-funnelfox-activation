# Swift Charts — BarMark Modifiers

Tổng hợp toàn bộ modifier áp dụng được cho `BarMark` (và phần lớn `ChartContent`) trong framework **Swift Charts** (iOS 16+). Một số modifier yêu cầu iOS 17+ sẽ được ghi chú rõ.

---

## 1. Khởi tạo `BarMark`

```swift
BarMark(
    x: .value("X", item.x),
    y: .value("Y", item.y),
    width: .automatic,      // .automatic | .fixed(20) | .ratio(0.6) | .inset(4)
    height: .automatic,     // tương tự — chỉ dùng khi vẽ bar ngang
    stacking: .standard     // .standard | .normalized | .center | .unstacked
)

// Bar dạng range (Gantt / khoảng giá trị)
BarMark(
    xStart: .value("Start", item.start),
    xEnd:   .value("End",   item.end),
    y:      .value("Task",  item.name)
)
```

### Các kiểu `MarkDimension`
| Giá trị | Ý nghĩa |
|---|---|
| `.automatic` | Để Swift Charts tự tính (mặc định) |
| `.fixed(CGFloat)` | Chiều rộng/cao cố định theo points |
| `.ratio(CGFloat)` | Tỉ lệ so với khoảng giữa 2 mark liền kề (0…1) |
| `.inset(CGFloat)` | Trừ vào kích thước mặc định |

### Các kiểu `MarkStackingMethod`
| Giá trị | Ý nghĩa |
|---|---|
| `.standard` | Stack chồng lên nhau theo giá trị (mặc định) |
| `.normalized` | Stack chuẩn hoá về 0…1 (100%) |
| `.center` | Stack đối xứng quanh trục 0 |
| `.unstacked` | Không stack — các bar đè lên nhau |

---

## 2. Màu sắc & tô nền

```swift
.foregroundStyle(.blue)                                  // màu cố định
.foregroundStyle(by: .value("Type", item.type))          // theo nhóm (auto legend)
.foregroundStyle(                                        // gradient
    LinearGradient(colors: [.blue, .purple],
                   startPoint: .bottom, endPoint: .top)
)
.opacity(0.8)
.opacity(by: .value("Count", item.count))                // alpha theo data
.blendMode(.multiply)
```

---

## 3. Viền & bo góc

```swift
.cornerRadius(6)                                          // bo góc
.lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 2]))      // chỉ áp dụng khi có stroke
```

> Lưu ý: `BarMark` không có API stroke riêng. Muốn vẽ viền, dùng `.foregroundStyle(.clear)` rồi overlay, hoặc dùng `.cornerRadius` + `.foregroundStyle`.

---

## 4. Kích thước & vị trí

```swift
.offset(x: 0, y: -4)                                     // dịch chuyển mark
.offset(yStart: -2, yEnd: 2)                              // dịch riêng đầu/cuối
.alignsMarkStylesWithPlotArea()                           // canh style theo plot area
```

---

## 5. Phân nhóm trực quan (visual encodings)

```swift
.foregroundStyle(by: .value("Category", item.category))  // màu theo nhóm
.position(by: .value("Group", item.group))               // tách bar cạnh nhau (grouped bar)
.position(by: .value("Group", item.group), axis: .horizontal)
```

---

## 6. Ký hiệu (Symbol) — dùng khi mix với PointMark/LineMark

```swift
.symbol(.circle)
.symbol(by: .value("Type", item.type))
.symbolSize(60)
.symbolSize(by: .value("Count", item.count))
```

> `BarMark` không hiển thị symbol trực tiếp, nhưng các modifier này có sẵn trên `ChartContent`.

---

## 7. Annotation (label đính kèm mark)

```swift
.annotation(
    position: .top,                                       // .top | .bottom | .leading | .trailing | .overlay | .automatic
    alignment: .center,
    spacing: 4
) {
    Text("\(item.count)")
        .font(.caption2)
        .foregroundStyle(.secondary)
}

// Bản nâng cao (iOS 17+) cho phép control overflow
.annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
    Text("\(item.count)")
}
```

### Các vị trí `AnnotationPosition`
| Giá trị | Ý nghĩa |
|---|---|
| `.automatic` | Tự chọn vị trí phù hợp |
| `.top` / `.bottom` | Trên / dưới mark |
| `.leading` / `.trailing` | Trái / phải mark |
| `.overlay` | Đè lên chính mark |
| `.topLeading`, `.topTrailing`, `.bottomLeading`, `.bottomTrailing` | 4 góc |

---

## 8. Accessibility

```swift
.accessibilityLabel("Số lượng \(item.type)")
.accessibilityValue("\(item.count) đơn vị")
.accessibilityHidden(false)
.accessibilityIdentifier("bar-\(item.type)")
```

---

## 9. Mặt nạ / clipping / z-order

```swift
.mask { Rectangle() }
.clipShape(RoundedRectangle(cornerRadius: 8))
.zIndex(1)                                               // mark nào vẽ đè lên
```

---

## 10. Interpolation & null handling (ít dùng cho Bar, hữu ích khi mix)

```swift
.interpolationMethod(.catmullRom)                        // chỉ ảnh hưởng Line/Area
```

---

## 11. Modifier ở cấp `Chart { ... }` (ảnh hưởng cả BarMark)

### 11.1 Scale & màu sắc
```swift
.chartForegroundStyleScale([                             // map màu cho từng nhóm
    "Cube": .blue, "Sphere": .green, "Pyramid": .orange
])
.chartForegroundStyleScale(range: [.blue, .green, .orange])

.chartXScale(domain: ["Cube", "Sphere", "Pyramid"])      // miền giá trị trục X
.chartYScale(domain: 0...10, range: .plotDimension(padding: 8))
```

### 11.2 Plot area
```swift
.chartPlotStyle { plot in
    plot.frame(height: 240)
        .background(.gray.opacity(0.05))
}
```

### 11.3 Trục (axis)
```swift
.chartXAxis {
    AxisMarks(values: .automatic) { value in
        AxisGridLine()
        AxisTick()
        AxisValueLabel()
    }
}
.chartYAxis { ... }
.chartXAxisLabel("Loại hình")
.chartYAxisLabel("Số lượng")
.chartXAxis(.hidden)
.chartYAxis(.hidden)
```

### 11.4 Legend
```swift
.chartLegend(position: .bottom, alignment: .leading, spacing: 8)
.chartLegend(.hidden)
.chartLegend(position: .top) {
    HStack { /* custom legend view */ }
}
```

### 11.5 Selection — iOS 17+
```swift
.chartXSelection(value: $selectedX)
.chartYSelection(value: $selectedY)
.chartXSelection(range: $selectedRange)
```

### 11.6 Scroll — iOS 17+
```swift
.chartScrollableAxes(.horizontal)
.chartXVisibleDomain(length: 7)                          // số mục hiển thị
.chartScrollPosition(x: $scrollX)
.chartScrollPosition(initialX: Date.now)
.chartScrollTargetBehavior(.valueAligned(matching: .init(hour: 0), majorAlignment: .matching(.init(day: 1))))
```

### 11.7 Overlay & background
```swift
.chartOverlay { proxy in
    GeometryReader { geo in
        Rectangle().fill(.clear).contentShape(Rectangle())
            .gesture(
                DragGesture().onChanged { value in
                    // proxy.value(atX:) để chuyển toạ độ → data
                }
            )
    }
}
.chartBackground { proxy in
    // vẽ nền tuỳ biến
}
```

---

## 12. Ví dụ tổng hợp

```swift
Chart(sampleData) { item in
    BarMark(
        x: .value("Shape", item.type),
        y: .value("Count", item.count),
        width: .ratio(0.7)
    )
    .foregroundStyle(by: .value("Shape", item.type))
    .position(by: .value("Group", item.group))           // grouped bar
    .cornerRadius(6)
    .opacity(selected == nil || selected == item.type ? 1 : 0.3)
    .annotation(position: .top, alignment: .center, spacing: 2) {
        Text("\(item.count)")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }
    .accessibilityLabel(item.type)
    .accessibilityValue("\(item.count)")
}
.chartForegroundStyleScale([
    "Cube": .blue, "Sphere": .green, "Pyramid": .orange, "Cylinder": .pink
])
.chartYScale(domain: 0...10)
.chartXAxis {
    AxisMarks { _ in
        AxisGridLine()
        AxisValueLabel().font(.caption)
    }
}
.chartLegend(position: .bottom)
.frame(height: 260)
```

---

## 13. Bảng tra nhanh

| Nhóm | Modifier chính |
|---|---|
| Khởi tạo | `BarMark(x:y:width:height:stacking:)`, `BarMark(xStart:xEnd:y:)` |
| Màu | `.foregroundStyle`, `.foregroundStyle(by:)`, `.opacity`, `.opacity(by:)`, `.blendMode` |
| Hình dạng | `.cornerRadius`, `.lineStyle`, `.clipShape`, `.mask` |
| Vị trí | `.offset`, `.position(by:)`, `.zIndex`, `.alignsMarkStylesWithPlotArea` |
| Nhóm | `.foregroundStyle(by:)`, `.position(by:)`, `.symbol(by:)` |
| Symbol | `.symbol`, `.symbolSize`, `.symbol(by:)`, `.symbolSize(by:)` |
| Label | `.annotation(position:alignment:spacing:)` |
| A11y | `.accessibilityLabel`, `.accessibilityValue`, `.accessibilityHidden`, `.accessibilityIdentifier` |
| Cấp Chart | `.chartXScale`, `.chartYScale`, `.chartForegroundStyleScale`, `.chartXAxis`, `.chartYAxis`, `.chartLegend`, `.chartPlotStyle`, `.chartOverlay`, `.chartBackground`, `.chartXSelection`, `.chartScrollableAxes` |
