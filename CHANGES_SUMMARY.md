# Tóm tắt các thay đổi để sửa lỗi Active SLAM

## Vấn đề ban đầu
Robot dừng khi map chưa quét hết vì `active_slam_node` báo `EXPLORATION_COMPLETE` dù log vẫn còn `RAW_FRONTIERS_FOUND count=1640 clusters=6`.

## Các thay đổi đã thực hiện

### 1. Sửa logic `_record_no_valid_reachable_frontiers()` (active_slam_node.py)

**Trước:**
- Set `exploration_complete=True` mà không kiểm tra `raw_frontier_count` còn lớn
- Không sử dụng `exploration_complete_min_frontier_cells`

**Sau:**
- Kiểm tra `raw_frontier_count >= max(min_frontier_cells, exploration_complete_min_frontier_cells)`
- Nếu raw frontier vẫn còn lớn:
  - Publish `FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE` thay vì `EXPLORATION_COMPLETE`
  - KHÔNG set `exploration_complete=True`
  - Cho phép thử relaxation/recovery
- Chỉ set `exploration_complete=True` khi raw frontier thật sự nhỏ
- Log rõ ràng threshold và raw_frontier_count

### 2. Xử lý path_unknown_cell linh hoạt hơn (active_slam_node.py)

**Trước:**
- `path_unknown_cell` bị reject cứng như `path_occupied_cell`
- Bị blacklist mạnh với path_safety blacklist

**Sau:**
- Đếm số unknown cells trong path
- Cho phép tối đa `max_unknown_cells_in_path` (mặc định 3) unknown cells
- Nếu <= threshold: publish `PATH_UNKNOWN_ALLOWED` và chấp nhận path
- Nếu > threshold: publish `PATH_UNKNOWN_TOO_MUCH_REJECTED` và reject
- **KHÔNG blacklist** path_unknown_cell để có thể thử lại sau (map có thể update)
- Occupied/lethal obstacle vẫn reject cứng và blacklist (giữ an toàn va chạm)

### 3. Bật blacklist_saturation_recovery (active_slam.yaml)

**Trước:**
```yaml
enable_blacklist_saturation_recovery: false
blacklist_saturation_clear_path_safety: false
```

**Sau:**
```yaml
enable_blacklist_saturation_recovery: true
blacklist_saturation_clear_path_safety: true
```

Khi blacklist làm valid candidates về 0, hệ thống sẽ:
- Clear no_path blacklist
- Clear path_safety blacklist
- Publish `BLACKLIST_SATURATION_RECOVERY`

### 4. Bật corner_escape (active_slam.yaml)

**Trước:**
```yaml
enable_corner_escape: false
corner_escape_trigger_cycles: 5
```

**Sau:**
```yaml
enable_corner_escape: true
corner_escape_trigger_cycles: 4
```

Khi có nhiều chu kỳ (4 cycles) có raw frontier nhưng valid candidate = 0, robot sẽ thử corner escape.

### 5. Tăng exploration_complete_min_frontier_cells (active_slam.yaml)

**Trước:**
```yaml
exploration_complete_min_frontier_cells: 0
```

**Sau:**
```yaml
exploration_complete_min_frontier_cells: 10
```

Đảm bảo chỉ kết thúc exploration khi raw frontier < 10 cells.

### 6. Thêm parameter max_unknown_cells_in_path

**Mới thêm:**
```yaml
max_unknown_cells_in_path: 3
```

Cho phép cấu hình số lượng unknown cells tối đa được chấp nhận trong path.

## Các log message mới

1. **FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE**: Raw frontier còn nhiều nhưng không có valid candidate
2. **PATH_UNKNOWN_ALLOWED**: Path có unknown cells nhưng <= threshold, được chấp nhận
3. **PATH_UNKNOWN_TOO_MUCH_REJECTED**: Path có quá nhiều unknown cells, bị reject
4. **BLACKLIST_SATURATION_RECOVERY**: Đã clear blacklist do saturation
5. **EXPLORATION_COMPLETE**: Thật sự kết thúc exploration (raw frontier < threshold)

## Kết quả mong đợi

1. Robot không dừng sớm khi còn nhiều raw frontier
2. Robot có thể đi qua path có ít unknown cells
3. Blacklist được clear tự động khi làm tắc nghẽn
4. Corner escape được kích hoạt khi cần
5. Log phân biệt rõ các trạng thái khác nhau
6. Occupied/lethal obstacle vẫn được reject cứng (an toàn)

## Cách test

1. Build lại package:
```bash
cd ~/ros2_ws
colcon build --packages-select bumperbot_active_slam
source install/setup.bash
```

2. Chạy active SLAM và quan sát log:
```bash
ros2 launch bumperbot_bringup active_slam.launch.py
```

3. Kiểm tra các log message mới xuất hiện đúng lúc
4. Xác nhận robot tiếp tục explore khi còn raw frontier
