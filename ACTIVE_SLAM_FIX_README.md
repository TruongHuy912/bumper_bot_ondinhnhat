# Hướng dẫn sử dụng bản sửa lỗi Active SLAM

## Tổng quan

Bản sửa lỗi này giải quyết vấn đề robot dừng sớm khi map chưa quét hết do logic `exploration_complete` không chính xác.

## Các file đã sửa

1. **src/bumperbot_active_slam/bumperbot_active_slam/active_slam_node.py**
   - Sửa `_record_no_valid_reachable_frontiers()`: kiểm tra raw_frontier_count
   - Sửa `_is_path_safe()`: cho phép một số unknown cells trong path
   - Sửa `_reject_pending_path_candidate()`: không blacklist path_unknown_cell

2. **src/bumperbot_active_slam/config/active_slam.yaml**
   - Bật `enable_blacklist_saturation_recovery: true`
   - Bật `enable_corner_escape: true`
   - Tăng `exploration_complete_min_frontier_cells: 10`
   - Thêm `max_unknown_cells_in_path: 3`

## Cài đặt

### 1. Build package

```bash
cd ~/ros2_ws
colcon build --packages-select bumperbot_active_slam
source install/setup.bash
```

### 2. Chạy Active SLAM

```bash
ros2 launch bumperbot_bringup active_slam.launch.py
```

## Các tham số có thể điều chỉnh

### exploration_complete_min_frontier_cells (mặc định: 10)
Số lượng raw frontier cells tối thiểu để kết thúc exploration.
- Tăng lên nếu muốn explore kỹ hơn
- Giảm xuống nếu muốn kết thúc sớm hơn

```yaml
exploration_complete_min_frontier_cells: 10
```

### max_unknown_cells_in_path (mặc định: 3)
Số lượng unknown cells tối đa được chấp nhận trong path.
- Tăng lên nếu muốn robot dám đi qua vùng unknown nhiều hơn
- Giảm xuống nếu muốn robot thận trọng hơn

```yaml
max_unknown_cells_in_path: 3
```

### corner_escape_trigger_cycles (mặc định: 4)
Số chu kỳ có raw frontier nhưng không có valid candidate trước khi kích hoạt corner escape.
- Giảm xuống để kích hoạt corner escape sớm hơn
- Tăng lên để thử nhiều lần hơn trước khi escape

```yaml
corner_escape_trigger_cycles: 4
```

### blacklist_saturation_ratio (mặc định: 0.55)
Tỷ lệ blacklist/total candidates để kích hoạt recovery.
- Giảm xuống để kích hoạt recovery sớm hơn
- Tăng lên để chỉ recovery khi blacklist thật sự nghiêm trọng

```yaml
blacklist_saturation_ratio: 0.55
```

## Monitoring và Debug

### 1. Xem log real-time

```bash
ros2 topic echo /active_slam/status
```

### 2. Các log message quan trọng

- **FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE**: Còn frontier nhưng không có candidate hợp lệ
- **PATH_UNKNOWN_ALLOWED**: Path có unknown cells nhưng được chấp nhận
- **PATH_UNKNOWN_TOO_MUCH_REJECTED**: Path có quá nhiều unknown cells
- **BLACKLIST_SATURATION_RECOVERY**: Đã clear blacklist
- **EXPLORATION_COMPLETE**: Thật sự kết thúc exploration

### 3. Kiểm tra frontier count

```bash
ros2 topic echo /active_slam/status | grep "RAW_FRONTIERS_FOUND"
```

### 4. Visualize trong RViz

Thêm các topic sau vào RViz:
- `/active_slam/frontiers` (MarkerArray): Hiển thị frontier clusters
- `/active_slam/selected_goal` (PoseStamped): Hiển thị goal được chọn

## Troubleshooting

### Robot vẫn dừng sớm

1. Kiểm tra `exploration_complete_min_frontier_cells`:
   ```bash
   ros2 param get /active_slam_node exploration_complete_min_frontier_cells
   ```

2. Tăng giá trị lên:
   ```bash
   ros2 param set /active_slam_node exploration_complete_min_frontier_cells 20
   ```

### Robot không dám đi qua vùng unknown

1. Tăng `max_unknown_cells_in_path`:
   ```bash
   ros2 param set /active_slam_node max_unknown_cells_in_path 5
   ```

2. Hoặc bật `allow_unknown_path_cells`:
   ```bash
   ros2 param set /active_slam_node allow_unknown_path_cells true
   ```

### Robot bị stuck ở góc

1. Kiểm tra corner_escape đã bật:
   ```bash
   ros2 param get /active_slam_node enable_corner_escape
   ```

2. Giảm trigger cycles:
   ```bash
   ros2 param set /active_slam_node corner_escape_trigger_cycles 3
   ```

### Blacklist làm tắc nghẽn

1. Kiểm tra blacklist recovery:
   ```bash
   ros2 param get /active_slam_node enable_blacklist_saturation_recovery
   ```

2. Giảm saturation ratio:
   ```bash
   ros2 param set /active_slam_node blacklist_saturation_ratio 0.4
   ```

## Testing

### Test 1: Kiểm tra không dừng sớm

1. Chạy active SLAM
2. Quan sát log khi còn nhiều frontier
3. Xác nhận thấy `FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE` thay vì `EXPLORATION_COMPLETE`

### Test 2: Kiểm tra path unknown

1. Đặt robot gần vùng có unknown cells
2. Quan sát log khi path planning
3. Xác nhận thấy `PATH_UNKNOWN_ALLOWED` khi có ít unknown cells

### Test 3: Kiểm tra blacklist recovery

1. Để robot explore đến khi nhiều goal bị blacklist
2. Quan sát log
3. Xác nhận thấy `BLACKLIST_SATURATION_RECOVERY` và blacklist được clear

### Test 4: Kiểm tra corner escape

1. Đặt robot ở góc có frontier nhưng không reach được
2. Đợi 4 cycles
3. Xác nhận thấy `CORNER_ESCAPE_CHECKING_PATH`

## Performance Tips

1. **Tăng tốc độ explore**: Tăng `known_area_speed_mps` và `mixed_area_speed_mps`
2. **Explore kỹ hơn**: Tăng `exploration_complete_min_frontier_cells`
3. **Thận trọng hơn**: Giảm `max_unknown_cells_in_path`
4. **Dám dạn hơn**: Tăng `max_unknown_cells_in_path` hoặc bật `allow_unknown_path_cells`

## Liên hệ

Nếu có vấn đề, kiểm tra log chi tiết:
```bash
ros2 run bumperbot_active_slam active_slam_node --ros-args --log-level debug
```
