#!/usr/bin/env bash
# Colocation migration driver.
# 1) git mv every file to its new home (dirs created as needed)
# 2) rewrite package:breakdex imports across lib/ + test/
# 3) report; caller runs flutter analyze / verify.sh to confirm.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

mvfile() {
  local src="$1" dst="$2"
  if [ ! -e "$src" ]; then echo "  SKIP missing: $src"; return; fi
  mkdir -p "$(dirname "$dst")"
  git mv "$src" "$dst"
}

echo "=== state machines ==="
mvfile lib/core/state_machines/move_creation/machine.dart   lib/features/moves/state/move_creation/machine.dart
mvfile lib/core/state_machines/move_creation/provider.dart  lib/features/moves/state/move_creation/provider.dart
mvfile lib/core/state_machines/move_detail/event.dart       lib/features/moves/state/move_detail/event.dart
mvfile lib/core/state_machines/move_detail/machine.dart     lib/features/moves/state/move_detail/machine.dart
mvfile lib/core/state_machines/move_detail/provider.dart    lib/features/moves/state/move_detail/provider.dart
mvfile lib/core/state_machines/move_detail/state.dart       lib/features/moves/state/move_detail/state.dart
mvfile lib/core/state_machines/combo_list/event.dart        lib/features/combos/state/combo_list/event.dart
mvfile lib/core/state_machines/combo_list/machine.dart      lib/features/combos/state/combo_list/machine.dart
mvfile lib/core/state_machines/combo_list/state.dart        lib/features/combos/state/combo_list/state.dart
mvfile lib/core/state_machines/combo_detail/machine.dart    lib/features/combos/state/combo_detail/machine.dart
mvfile lib/core/state_machines/combo_detail/provider.dart   lib/features/combos/state/combo_detail/provider.dart

echo "=== moves cluster: screens ==="
mvfile lib/features/move_list/move_list_screen.dart                  lib/features/moves/screens/move_list_screen.dart
mvfile lib/features/move_list/move_list_screen_previews.dart         lib/features/moves/screens/move_list_screen_previews.dart
mvfile lib/features/move_detail/move_detail_screen.dart              lib/features/moves/screens/move_detail_screen.dart
mvfile lib/features/move_detail/move_detail_screen_previews.dart     lib/features/moves/screens/move_detail_screen_previews.dart
mvfile lib/features/move_category/move_category_screen.dart          lib/features/moves/screens/move_category_screen.dart
mvfile lib/features/move_category/move_category_screen_previews.dart lib/features/moves/screens/move_category_screen_previews.dart
mvfile lib/features/move_analysis/move_analysis_screen.dart          lib/features/moves/screens/move_analysis_screen.dart
mvfile lib/features/move_analysis/move_analysis_screen_previews.dart lib/features/moves/screens/move_analysis_screen_previews.dart
mvfile lib/features/add/add_screen.dart                              lib/features/moves/screens/add_screen.dart
mvfile lib/features/add/add_screen_previews.dart                     lib/features/moves/screens/add_screen_previews.dart

echo "=== moves cluster: widgets ==="
mvfile lib/features/move_list/widgets/combo_grid_cell.dart        lib/features/moves/widgets/combo_grid_cell.dart
mvfile lib/features/move_list/widgets/combo_row.dart              lib/features/moves/widgets/combo_row.dart
mvfile lib/features/move_list/widgets/library_date_line_format.dart lib/features/moves/widgets/library_date_line_format.dart
mvfile lib/features/move_list/widgets/move_grid_cell.dart         lib/features/moves/widgets/move_grid_cell.dart
mvfile lib/features/move_list/widgets/move_row.dart               lib/features/moves/widgets/move_row.dart
mvfile lib/features/move_list/widgets/study_card.dart             lib/features/moves/widgets/study_card.dart
mvfile lib/features/move_detail/widgets/move_detail_caption_line.dart lib/features/moves/widgets/move_detail_caption_line.dart
mvfile lib/features/move_detail/widgets/move_detail_overlays.dart     lib/features/moves/widgets/move_detail_overlays.dart
mvfile lib/features/move_analysis/widgets/analysis_toolbar.dart    lib/features/moves/widgets/analysis_toolbar.dart
mvfile lib/features/move_analysis/widgets/pose_overlay.dart        lib/features/moves/widgets/pose_overlay.dart
mvfile lib/features/move_analysis/widgets/skeleton_3d_panel.dart   lib/features/moves/widgets/skeleton_3d_panel.dart
mvfile lib/features/add/widgets/clip_metadata_form.dart            lib/features/moves/widgets/clip_metadata_form.dart

echo "=== moves cluster: providers ==="
mvfile lib/features/move_analysis/providers/analysis_providers.dart lib/features/moves/providers/analysis_providers.dart

echo "=== video_editor sub-feature ==="
for f in robust_trim_timeline robust_video_editor_view simplified_video_editor_screen simplified_video_editor_screen_previews trim_timeline_math video_edit_geometry video_editor_controller video_editor_screen video_editor_screen_previews; do
  mvfile "lib/features/video_editor/$f.dart" "lib/features/moves/video_editor/$f.dart"
done

echo "=== instax_viewer sub-feature ==="
for f in instax_video_card instax_viewer_screen instax_viewer_screen_previews; do
  mvfile "lib/features/instax_viewer/$f.dart" "lib/features/moves/instax_viewer/$f.dart"
done

echo "=== combos cluster: screens ==="
mvfile lib/features/combos/combos_screen.dart                  lib/features/combos/screens/combos_screen.dart
mvfile lib/features/combos/combos_screen_previews.dart         lib/features/combos/screens/combos_screen_previews.dart
mvfile lib/features/combos/plan_combo_flow.dart                lib/features/combos/screens/plan_combo_flow.dart
mvfile lib/features/combo_detail/combo_detail_screen.dart      lib/features/combos/screens/combo_detail_screen.dart
mvfile lib/features/combo_detail/combo_detail_screen_previews.dart lib/features/combos/screens/combo_detail_screen_previews.dart
mvfile lib/features/create_combo/create_combo_screen.dart      lib/features/combos/screens/create_combo_screen.dart
mvfile lib/features/create_combo/create_combo_screen_previews.dart lib/features/combos/screens/create_combo_screen_previews.dart

echo "=== combos cluster: widgets ==="
mvfile lib/features/combo_detail/widgets/jot_composer.dart               lib/features/combos/widgets/jot_composer.dart
mvfile lib/features/combo_detail/widgets/journal_list.dart               lib/features/combos/widgets/journal_list.dart
mvfile lib/features/combo_detail/widgets/library_video_picker_sheet.dart lib/features/combos/widgets/library_video_picker_sheet.dart
mvfile lib/features/combo_detail/widgets/status_tag.dart                 lib/features/combos/widgets/status_tag.dart

echo "=== domain models (single owners) ==="
mvfile lib/core/models/move_creation.dart          lib/features/moves/domain/move_creation.dart
mvfile lib/core/models/move_archive_reason.dart    lib/features/moves/domain/move_archive_reason.dart
mvfile lib/core/models/move_detail_caption.dart    lib/features/moves/domain/move_detail_caption.dart
mvfile lib/core/models/pose_frame.dart             lib/features/moves/domain/pose_frame.dart
mvfile lib/core/models/pose_joint.dart             lib/features/moves/domain/pose_joint.dart
mvfile lib/core/models/library_sort.dart           lib/features/moves/domain/library_sort.dart
mvfile lib/core/models/library_month_sections.dart lib/features/moves/domain/library_month_sections.dart
mvfile lib/core/models/library_date_line.dart      lib/features/moves/domain/library_date_line.dart
mvfile lib/core/models/library_category_activity.dart lib/features/moves/domain/library_category_activity.dart
mvfile lib/core/models/add_flow_order.dart         lib/features/moves/domain/add_flow_order.dart
mvfile lib/core/models/combo_stats.dart            lib/features/combos/domain/combo_stats.dart

echo "=== rewrite imports ==="
python3 scripts/colocate_migration.py

echo "=== remove now-empty source dirs ==="
rmdir lib/features/move_list/widgets lib/features/move_list 2>/dev/null || true
rmdir lib/features/move_detail/widgets lib/features/move_detail 2>/dev/null || true
rmdir lib/features/move_category 2>/dev/null || true
rmdir lib/features/move_analysis/widgets lib/features/move_analysis/providers lib/features/move_analysis 2>/dev/null || true
rmdir lib/features/add/widgets lib/features/add 2>/dev/null || true
rmdir lib/features/video_editor 2>/dev/null || true
rmdir lib/features/instax_viewer 2>/dev/null || true
rmdir lib/features/combo_detail/widgets lib/features/combo_detail 2>/dev/null || true
rmdir lib/features/create_combo 2>/dev/null || true
rmdir lib/core/state_machines/move_creation lib/core/state_machines/move_detail 2>/dev/null || true
rmdir lib/core/state_machines/combo_list lib/core/state_machines/combo_detail 2>/dev/null || true

echo "=== done. status ==="
git status --short | head -40
echo "..."
echo "Total changed: $(git status --short | wc -l | tr -d ' ') files"
