#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
drive_file="$repo_root/ball_chaser/src/drive_bot.cpp"
image_file="$repo_root/ball_chaser/src/process_image.cpp"

if [[ ! -f "$drive_file" || ! -f "$image_file" ]]; then
  echo "Missing target files in ball_chaser/src" >&2
  exit 1
fi

if grep -q "handle_drive_request" "$drive_file" || grep -q "#include <numeric>" "$image_file"; then
  echo "Files already patched. No changes applied." >&2
  exit 0
fi

if ! grep -q "while (ros::ok())" "$drive_file" || ! grep -q "TODO: Include the ball_chaser \"DriveToTarget\"" "$drive_file"; then
  echo "drive_bot.cpp does not look like the skeleton file" >&2
  exit 1
fi

if ! grep -q "int white_pixel = 255;" "$image_file" || ! grep -q "TODO: Loop through each pixel" "$image_file"; then
  echo "process_image.cpp does not look like the skeleton file" >&2
  exit 1
fi

tmp_file="$(mktemp)"
awk '
  BEGIN { seen_include = 0; inserted_func = 0; skip_loop = 0; }
  /#include "ball_chaser\/DriveToTarget.h"/ { seen_include = 1 }
  {
    if ($0 ~ /TODO: Include the ball_chaser "DriveToTarget"/) {
      print $0
      if (!seen_include) {
        print "#include \"ball_chaser/DriveToTarget.h\""
        seen_include = 1
      }
      next
    }

    if ($0 ~ /^int main/ && !inserted_func) {
      print "bool handle_drive_request(ball_chaser::DriveToTarget::Request& req,"
      print "    ball_chaser::DriveToTarget::Response& res)"
      print "{"
      print "    geometry_msgs::Twist motor_command;"
      print "    motor_command.linear.x = req.linear_x;"
      print "    motor_command.angular.z = req.angular_z;"
      print ""
      print "    motor_command_publisher.publish(motor_command);"
      print "    res.msg_feedback;"
      print ""
      print "    if(req.linear_x == 0)"
      print "    {"
      print "        if(req.angular_z == 0)"
      print "        {"
      print "            res.msg_feedback = \"complete stop\";"
      print "        }"
      print "        else if(req.angular_z > 0)"
      print "        {"
      print "            res.msg_feedback = \"drive left\";"
      print "        }"
      print "        else if(req.angular_z < 0)"
      print "        {"
      print "            res.msg_feedback = \"drive right\";"
      print "        }"
      print "    }"
      print "    else if(req.linear_x > 0 && req.angular_z == 0)"
      print "    {"
      print "        res.msg_feedback = \"drive forward\";"
      print "    }"
      print "    else if(req.linear_x < 0 && req.angular_z == 0)"
      print "    {"
      print "        res.msg_feedback = \"drive backward\";"
      print "    }"
      print ""
      print "    ROS_INFO_STREAM(res.msg_feedback);"
      print "    return true;"
      print "}"
      print ""
      inserted_func = 1
      print $0
      next
    }

    if ($0 ~ /TODO: Define a drive \/ball_chaser\/command_robot service/) {
      print $0
      print "        ros::ServiceServer service = n.advertiseService(\"/ball_chaser/command_robot\", handle_drive_request);"
      next
    }

    if ($0 ~ /TODO: Delete the loop/) {
      print $0
      print "        ROS_INFO(\"Ready to move!\\n\");"
      print "        // TODO: Handle ROS communication events"
      print "        ros::spin();"
      skip_loop = 1
      next
    }

    if (skip_loop) {
      if ($0 ~ /\/\/ros::spin\(\);/) { skip_loop = 0 }
      next
    }

    print $0
  }
' "$drive_file" > "$tmp_file"
mv "$tmp_file" "$drive_file"

tmp_file="$(mktemp)"
awk '
  BEGIN { seen_numeric = 0; in_drive = 0; in_proc = 0; skip_body = 0; }
  /#include <numeric>/ { seen_numeric = 1 }
  {
    if ($0 ~ /#include <sensor_msgs\/Image.h>/) {
      print $0
      if (!seen_numeric) {
        print "#include <numeric>"
        seen_numeric = 1
      }
      next
    }

    if ($0 ~ /^void drive_robot\(/) { print $0; in_drive = 1; next }
    if (in_drive && $0 ~ /{/) {
      print "{"
      print "    ball_chaser::DriveToTarget srv;"
      print "    srv.request.linear_x = lin_x;"
      print "    srv.request.angular_z = ang_z;"
      print ""
      print "    if(!client.call(srv))"
      print "        ROS_ERROR(\"Failed to call service command robot\");"
      skip_body = 1
      in_drive = 0
      next
    }
    if (skip_body) {
      if ($0 ~ /^}/) { print "}"; skip_body = 0 }
      next
    }

    if ($0 ~ /^void process_image_callback\(/) { print $0; in_proc = 1; next }
    if (in_proc && $0 ~ /{/) {
      print "{"
      print "    const float lin_vel = 0.5;"
      print "    const float angular_vel = 0.5;"
      print "    const int white_pixel = 255;"
      print "    int col_size = img.step;"
      print "    const int step_div = img.step / 3; //img.step = 2400, 800 x R-G-B"
      print "    int white_count[] = {0, 0, 0};"
      print "    int cur_col = 0;"
      print ""
      print "    // TODO: Loop through each pixel in the image and check if there's a bright white one"
      print "    // Then, identify if this pixel falls in the left, mid, or right side of the image"
      print "    // Depending on the white ball position, call the drive_bot function and pass velocities to it"
      print "    // Request a stop when there's no white ball seen by the camera"
      print "    for(int i = 0; i < img.height * img.step; i += 3)"
      print "    {"
      print "        bool white_check = img.data[i] == white_pixel && img.data[i + 1] == white_pixel && img.data[i + 2] == white_pixel;"
      print "        if(white_check)"
      print "        {"
      print "            cur_col = i % img.step;"
      print ""
      print "            if(cur_col < step_div)"
      print "            {"
      print "                // left"
      print "                white_count[0] += 1;"
      print "            }"
      print "            else if (cur_col > 2 * step_div)"
      print "            {"
      print "                // right"
      print "                white_count[2] += 1;"
      print "            }"
      print "            else"
      print "            {"
      print "                // forward"
      print "                white_count[1] += 1;"
      print "            }"
      print ""
      print "        }"
      print "    }"
      print ""
      print "    bool zero_check = white_count[0] > 0 && white_count[1] > 0 && white_count[2] > 0;"
      print "    bool non_zero = white_count[0] == 0 && white_count[1] == 0 && white_count[2] == 0;"
      print ""
      print "    if(non_zero)"
      print "    {"
      print "        drive_robot(0.0, 0.0);"
      print "    }"
      print "    else if (zero_check)"
      print "    {"
      print "        int white_limit = 0.75 * (step_div *  img.height);"
      print "        int total_white = std::accumulate(white_count, white_count + 3, 0);"
      print ""
      print "        if(total_white >= white_limit)"
      print "        {"
      print "            // move backward if the robot close to the target"
      print "            drive_robot(-lin_vel, 0.0);"
      print "        }"
      print "        else"
      print "        {"
      print "            // complete stop"
      print "            drive_robot(0.0, 0.0);"
      print "        }"
      print "    }"
      print "    else if(white_count[0] > white_count[1] && white_count[0] > white_count[2])"
      print "    {"
      print "        // move left"
      print "        //drive_robot(0.0, 0.0);"
      print "        drive_robot(0.0, angular_vel);"
      print "    }"
      print "    else if (white_count[0] < white_count[2] && white_count[1] < white_count[2])"
      print "    {"
      print "        // move right"
      print "        //drive_robot(0.0, 0.0);"
      print "        drive_robot(0.0, -angular_vel);"
      print "    }"
      print "    else if(white_count[0] == 0 && white_count[1] > 0 && white_count[2] == 0)"
      print "    {"
      print "        // move forward"
      print "        drive_robot(lin_vel, 0.0);"
      print "    }"
      skip_body = 1
      in_proc = 0
      next
    }
    if (skip_body) {
      if ($0 ~ /^}/) { print "}"; skip_body = 0 }
      next
    }

    if ($0 ~ /int white_pixel = 255;/) { next }

    print $0
  }
' "$image_file" > "$tmp_file"
mv "$tmp_file" "$image_file"

if ! grep -q "handle_drive_request" "$drive_file" || ! grep -q "#include <numeric>" "$image_file"; then
  echo "Patch did not apply cleanly to both files" >&2
  exit 1
fi

echo "Patched: $drive_file"
echo "Patched: $image_file"
