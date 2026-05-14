#!/bin/bash

# Script kiểm tra các thay đổi Active SLAM

echo "=========================================="
echo "Test Active SLAM Fix"
echo "=========================================="
echo ""

# Màu sắc cho output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Kiểm tra node có đang chạy không
check_node_running() {
    if ros2 node list | grep -q "active_slam_node"; then
        echo -e "${GREEN}✓${NC} active_slam_node đang chạy"
        return 0
    else
        echo -e "${RED}✗${NC} active_slam_node KHÔNG chạy"
        echo "Vui lòng chạy: ros2 launch bumperbot_bringup active_slam.launch.py"
        return 1
    fi
}

# Kiểm tra parameter
check_parameter() {
    local param_name=$1
    local expected_value=$2
    local actual_value=$(ros2 param get /active_slam_node $param_name 2>/dev/null | grep -oP '(?<=value: ).*')
    
    if [ "$actual_value" == "$expected_value" ]; then
        echo -e "${GREEN}✓${NC} $param_name = $actual_value"
        return 0
    else
        echo -e "${RED}✗${NC} $param_name = $actual_value (expected: $expected_value)"
        return 1
    fi
}

# Main test
main() {
    echo "1. Kiểm tra node đang chạy..."
    if ! check_node_running; then
        exit 1
    fi
    echo ""
    
    echo "2. Kiểm tra các parameter quan trọng..."
    
    check_parameter "exploration_complete_min_frontier_cells" "10"
    check_parameter "enable_blacklist_saturation_recovery" "True"
    check_parameter "enable_corner_escape" "True"
    check_parameter "corner_escape_trigger_cycles" "4"
    check_parameter "max_unknown_cells_in_path" "3"
    check_parameter "blacklist_saturation_clear_path_safety" "True"
    
    echo ""
    echo "3. Kiểm tra topics..."
    
    if ros2 topic list | grep -q "/active_slam/status"; then
        echo -e "${GREEN}✓${NC} /active_slam/status topic exists"
    else
        echo -e "${RED}✗${NC} /active_slam/status topic NOT found"
    fi
    
    if ros2 topic list | grep -q "/active_slam/frontiers"; then
        echo -e "${GREEN}✓${NC} /active_slam/frontiers topic exists"
    else
        echo -e "${RED}✗${NC} /active_slam/frontiers topic NOT found"
    fi
    
    echo ""
    echo "4. Monitor status messages (Ctrl+C để dừng)..."
    echo -e "${YELLOW}Quan sát các message sau:${NC}"
    echo "  - FRONTIERS_REMAIN_BUT_NO_VALID_CANDIDATE"
    echo "  - PATH_UNKNOWN_ALLOWED"
    echo "  - PATH_UNKNOWN_TOO_MUCH_REJECTED"
    echo "  - BLACKLIST_SATURATION_RECOVERY"
    echo "  - EXPLORATION_COMPLETE"
    echo ""
    
    timeout 10 ros2 topic echo /active_slam/status --once 2>/dev/null || echo -e "${YELLOW}Không nhận được message trong 10s${NC}"
    
    echo ""
    echo "=========================================="
    echo "Test hoàn tất!"
    echo "=========================================="
}

main
