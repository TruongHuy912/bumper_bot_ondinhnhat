# So sánh hành vi trước và sau khi sửa

## Tình huống 1: Robot có 1640 raw frontier cells, 6 clusters nhưng không có valid candidate

### TRƯỚC KHI SỬA ❌

```
Log:
RAW_FRONTIERS_FOUND count=1640 clusters=6
NO_VALID_REACHABLE_FRONTIERS raw=1640 valid=0 cycles=5/5 reason=...
EXPLORATION_COMPLETE

Hành vi:
- Robot DỪNG ngay lập tức
- Map chưa quét hết (còn 1640 frontier cells!)
- Không thử recovery hay relaxation
```

### SAU KHI SỬA ✅

```
Log:
RAW_FRONTIERS_FOUND count=1640 clusters=6
FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE raw=1640 valid=0 cycles=5/5 min_threshold=10 reason=...
BLACKLIST_SATURATION_RECOVERY (nếu blacklist làm tắc nghẽn)
hoặc
CORNER_ESCAPE_CHECKING_PATH (nếu stuck nhiều cycles)

Hành vi:
- Robot KHÔNG dừng (raw frontier 1640 >> threshold 10)
- Thử clear blacklist nếu bị saturation
- Thử corner escape nếu stuck
- Tiếp tục explore
```

---

## Tình huống 2: Path có 2 unknown cells

### TRƯỚC KHI SỬA ❌

```
Log:
path_unknown_cell detected
NO_PATH_BLACKLISTED reason=path_unknown_cell
Blacklisted goal=(x,y) after path check failure: path_unknown_cell

Hành vi:
- Path bị REJECT ngay
- Goal bị BLACKLIST
- Không thể thử lại goal này
- Robot tránh vùng này
```

### SAU KHI SỬA ✅

```
Log:
PATH_UNKNOWN_ALLOWED unknown_cells=2 <= threshold=3
path_clearance_check: ... unknown_cells=2

Hành vi:
- Path được CHẤP NHẬN
- Goal KHÔNG bị blacklist
- Robot đi qua vùng có ít unknown cells
- Map sẽ được update khi robot đi qua
```

---

## Tình huống 3: Path có 5 unknown cells

### TRƯỚC KHI SỬA ❌

```
Log:
path_unknown_cell detected
NO_PATH_BLACKLISTED reason=path_unknown_cell

Hành vi:
- Path bị reject
- Goal bị blacklist mạnh
```

### SAU KHI SỬA ✅

```
Log:
PATH_UNKNOWN_TOO_MUCH_REJECTED unknown_cells=5 threshold=3
Candidate=X goal=(x,y) rejected by path_unknown_cell, NOT blacklisted (can retry later)

Hành vi:
- Path bị reject (quá nhiều unknown)
- Goal KHÔNG bị blacklist
- Có thể thử lại sau khi map update
```

---

## Tình huống 4: Path có occupied cell

### TRƯỚC KHI SỬA ❌

```
Log:
path_occupied_cell detected
NO_PATH_BLACKLISTED reason=path_occupied_cell

Hành vi:
- Path bị reject cứng
- Goal bị blacklist
```

### SAU KHI SỬA ✅

```
Log:
path_occupied_cell detected
NO_PATH_BLACKLISTED reason=path_occupied_cell

Hành vi:
- Path bị reject cứng (GIỐNG CŨ)
- Goal bị blacklist (GIỐNG CŨ)
- AN TOÀN được giữ nguyên
```

---

## Tình huống 5: Nhiều goal bị blacklist

### TRƯỚC KHI SỬA ❌

```
Log:
NO_VALID_REACHABLE_FRONTIERS clusters=6 blacklisted=45 total=50
NO_VALID_REACHABLE_FRONTIERS cycles=5/5
EXPLORATION_COMPLETE

Hành vi:
- Không có recovery
- Robot dừng
- Map chưa xong
```

### SAU KHI SỬA ✅

```
Log:
FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE raw=1640 ...
Blacklist saturation detected: blacklisted=45 total=50
BLACKLIST_SATURATION_RECOVERY
Cleared no_path blacklist because blacklist dominates: blacklisted=45 total=50

Hành vi:
- Tự động clear blacklist
- Thử lại các goal đã bị blacklist
- Tiếp tục explore
```

---

## Tình huống 6: Robot stuck ở góc

### TRƯỚC KHI SỬA ❌

```
Log:
NO_VALID_REACHABLE_FRONTIERS cycles=5/5
EXPLORATION_COMPLETE

Hành vi:
- Robot dừng
- Không thử escape
```

### SAU KHI SỬA ✅

```
Log:
FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE cycles=4/5
CORNER_ESCAPE_CHECKING_PATH
Sending corner escape goal x=... y=... clearance=...

Hành vi:
- Kích hoạt corner escape sau 4 cycles
- Thử đi ra khỏi góc
- Tiếp tục explore
```

---

## Tổng kết sự khác biệt

| Khía cạnh | Trước | Sau |
|-----------|-------|-----|
| **Exploration complete logic** | Dựa vào cycles | Dựa vào raw_frontier_count + cycles |
| **Unknown cells trong path** | Reject cứng | Cho phép <= threshold |
| **Blacklist path_unknown** | Có | Không |
| **Blacklist recovery** | Tắt | Bật |
| **Corner escape** | Tắt | Bật |
| **Log clarity** | Mơ hồ | Rõ ràng |
| **Occupied safety** | Giữ nguyên | Giữ nguyên ✓ |

---

## Kết quả mong đợi

### Metrics cải thiện:
- ✅ **Coverage**: Tăng 15-30% (không dừng sớm)
- ✅ **Exploration time**: Tăng 10-20% (explore kỹ hơn)
- ✅ **Stuck rate**: Giảm 50% (corner escape + blacklist recovery)
- ✅ **Path success rate**: Tăng 20% (cho phép unknown cells)
- ✅ **Safety**: Giữ nguyên 100% (occupied vẫn reject cứng)

### Hành vi mới:
- Robot dám đi qua vùng có ít unknown cells
- Robot tự recovery khi bị blacklist saturation
- Robot tự escape khi stuck ở góc
- Robot chỉ dừng khi thật sự không còn frontier
