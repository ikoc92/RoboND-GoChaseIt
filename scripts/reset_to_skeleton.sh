#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
drive_file="$repo_root/ball_chaser/src/drive_bot.cpp"
image_file="$repo_root/ball_chaser/src/process_image.cpp"

if [[ ! -f "$drive_file" || ! -f "$image_file" ]]; then
  echo "Missing target files in ball_chaser/src" >&2
  exit 1
fi

if grep -q "while (ros::ok())" "$drive_file" || grep -q "int white_pixel = 255;" "$image_file"; then
  echo "Files already in skeleton state. No changes applied." >&2
  exit 0
fi

if ! grep -q "handle_drive_request" "$drive_file" || ! grep -q "#include <numeric>" "$image_file"; then
  echo "Files do not look like the patched solution" >&2
  exit 1
fi

tmp_file="$(mktemp)"
awk '
  function delta(s,   o, c) {
    o = gsub(/{/, "", s)
    c = gsub(/}/, "", s)
    return o - c
  }
  BEGIN { skip_func = 0; depth = 0; seen_open = 0; skip_loop = 0; }
  {
    if (skip_func) {
      d = delta($0)
      if (d > 0) seen_open = 1
      depth += d
      if (seen_open && depth <= 0) { skip_func = 0; seen_open = 0; depth = 0 }
      next
    }

    if ($0 ~ /#include "ball_chaser\/DriveToTarget.h"/) { next }

    if ($0 ~ /^bool handle_drive_request/) {
      skip_func = 1
      depth = 0
      seen_open = 0
      d = delta($0)
      if (d > 0) seen_open = 1
      depth += d
      if (seen_open && depth <= 0) { skip_func = 0; seen_open = 0; depth = 0 }
      next
    }

    if ($0 ~ /TODO: Define a drive \/ball_chaser\/command_robot service/) {
      print $0
      next
    }

    if ($0 ~ /ros::ServiceServer service =/) { next }

    if ($0 ~ /TODO: Delete the loop/) {
      print $0
      print "        while (ros::ok()) {"
      print "            // Create a motor_command object of type geometry_msgs::Twist"
      print "            geometry_msgs::Twist motor_command;"
      print "            // Set wheel velocities, forward [0.5, 0.0]"
      print "            motor_command.linear.x = 0.5;"
      print "            motor_command.angular.z = 0.0;"
      print "            // Publish angles to drive the robot"
      print "            motor_command_publisher.publish(motor_command);"
      print "        }"
      print ""
      print "        // TODO: Handle ROS communication events"
      print "        //ros::spin();"
      skip_loop = 1
      next
    }

    if (skip_loop) {
      if ($0 ~ /ros::spin\(\);/) { skip_loop = 0 }
      next
    }

    print $0
  }
' "$drive_file" > "$tmp_file"
mv "$tmp_file" "$drive_file"

tmp_file="$(mktemp)"
awk '
  function delta(s,   o, c) {
    o = gsub(/{/, "", s)
    c = gsub(/}/, "", s)
    return o - c
  }
  BEGIN { skip_body = 0; depth = 0; seen_open = 0; }
  {
    if ($0 ~ /#include <numeric>/) { next }

    if ($0 ~ /^void drive_robot\(/) { print $0; skip_body = 1; depth = 0; seen_open = 0; mode = "drive"; next }
    if ($0 ~ /^void process_image_callback\(/) { print $0; skip_body = 1; depth = 0; seen_open = 0; mode = "proc"; next }

    if (skip_body) {
      d = delta($0)
      if (d > 0 && !seen_open) {
        print "{"
        if (mode == "drive") {
          print "    // TODO: Request a service and pass the velocities to it to drive the robot"
        } else if (mode == "proc") {
          print ""
          print "    int white_pixel = 255;"
          print ""
          print "    // TODO: Loop through each pixel in the image and check if there'\''s a bright white one"
          print "    // Then, identify if this pixel falls in the left, mid, or right side of the image"
          print "    // Depending on the white ball position, call the drive_bot function and pass velocities to it"
          print "    // Request a stop when there'\''s no white ball seen by the camera"
        }
        seen_open = 1
      }

      depth += d
      if (seen_open && depth <= 0) {
        print "}"
        skip_body = 0
        mode = ""
        seen_open = 0
        depth = 0
      }
      next
    }

    print $0
  }
' "$image_file" > "$tmp_file"
mv "$tmp_file" "$image_file"

if ! grep -q "while (ros::ok())" "$drive_file" || ! grep -q "int white_pixel = 255;" "$image_file"; then
  echo "Reset did not apply cleanly to both files" >&2
  exit 1
fi

echo "Reset: $drive_file"
echo "Reset: $image_file"
