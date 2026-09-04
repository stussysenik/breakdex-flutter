#!/usr/bin/env python3
"""One-time colocation migration: rewrite package:breakdex import paths.

Run AFTER git mv has moved the files. Replaces old import paths with new ones
across lib/ and test/. Idempotent. Pure string replacement on the
`package:breakdex/<path>` form, longest-path-first to avoid substring clashes.
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# (old_suffix, new_suffix) — applied to `package:breakdex/<suffix>`.
# Order: longest old_suffix first (handled by sort below).
REPLACEMENTS = [
    # --- state machines ---
    ("core/state_machines/move_creation/machine.dart",
     "features/moves/state/move_creation/machine.dart"),
    ("core/state_machines/move_creation/provider.dart",
     "features/moves/state/move_creation/provider.dart"),
    ("core/state_machines/move_detail/event.dart",
     "features/moves/state/move_detail/event.dart"),
    ("core/state_machines/move_detail/machine.dart",
     "features/moves/state/move_detail/machine.dart"),
    ("core/state_machines/move_detail/provider.dart",
     "features/moves/state/move_detail/provider.dart"),
    ("core/state_machines/move_detail/state.dart",
     "features/moves/state/move_detail/state.dart"),
    ("core/state_machines/combo_list/event.dart",
     "features/combos/state/combo_list/event.dart"),
    ("core/state_machines/combo_list/machine.dart",
     "features/combos/state/combo_list/machine.dart"),
    ("core/state_machines/combo_list/state.dart",
     "features/combos/state/combo_list/state.dart"),
    ("core/state_machines/combo_detail/machine.dart",
     "features/combos/state/combo_detail/machine.dart"),
    ("core/state_machines/combo_detail/provider.dart",
     "features/combos/state/combo_detail/provider.dart"),
    # --- moves cluster: screens ---
    ("features/move_list/move_list_screen.dart",
     "features/moves/screens/move_list_screen.dart"),
    ("features/move_list/move_list_screen_previews.dart",
     "features/moves/screens/move_list_screen_previews.dart"),
    ("features/move_detail/move_detail_screen.dart",
     "features/moves/screens/move_detail_screen.dart"),
    ("features/move_detail/move_detail_screen_previews.dart",
     "features/moves/screens/move_detail_screen_previews.dart"),
    ("features/move_category/move_category_screen.dart",
     "features/moves/screens/move_category_screen.dart"),
    ("features/move_category/move_category_screen_previews.dart",
     "features/moves/screens/move_category_screen_previews.dart"),
    ("features/move_analysis/move_analysis_screen.dart",
     "features/moves/screens/move_analysis_screen.dart"),
    ("features/move_analysis/move_analysis_screen_previews.dart",
     "features/moves/screens/move_analysis_screen_previews.dart"),
    ("features/add/add_screen.dart",
     "features/moves/screens/add_screen.dart"),
    ("features/add/add_screen_previews.dart",
     "features/moves/screens/add_screen_previews.dart"),
    # --- moves cluster: widgets ---
    ("features/move_list/widgets/combo_grid_cell.dart",
     "features/moves/widgets/combo_grid_cell.dart"),
    ("features/move_list/widgets/combo_row.dart",
     "features/moves/widgets/combo_row.dart"),
    ("features/move_list/widgets/library_date_line_format.dart",
     "features/moves/widgets/library_date_line_format.dart"),
    ("features/move_list/widgets/move_grid_cell.dart",
     "features/moves/widgets/move_grid_cell.dart"),
    ("features/move_list/widgets/move_row.dart",
     "features/moves/widgets/move_row.dart"),
    ("features/move_list/widgets/study_card.dart",
     "features/moves/widgets/study_card.dart"),
    ("features/move_detail/widgets/move_detail_caption_line.dart",
     "features/moves/widgets/move_detail_caption_line.dart"),
    ("features/move_detail/widgets/move_detail_overlays.dart",
     "features/moves/widgets/move_detail_overlays.dart"),
    ("features/move_analysis/widgets/analysis_toolbar.dart",
     "features/moves/widgets/analysis_toolbar.dart"),
    ("features/move_analysis/widgets/pose_overlay.dart",
     "features/moves/widgets/pose_overlay.dart"),
    ("features/move_analysis/widgets/skeleton_3d_panel.dart",
     "features/moves/widgets/skeleton_3d_panel.dart"),
    ("features/add/widgets/clip_metadata_form.dart",
     "features/moves/widgets/clip_metadata_form.dart"),
    # --- moves cluster: providers ---
    ("features/move_analysis/providers/analysis_providers.dart",
     "features/moves/providers/analysis_providers.dart"),
    # --- video_editor sub-feature ---
    ("features/video_editor/robust_trim_timeline.dart",
     "features/moves/video_editor/robust_trim_timeline.dart"),
    ("features/video_editor/robust_video_editor_view.dart",
     "features/moves/video_editor/robust_video_editor_view.dart"),
    ("features/video_editor/simplified_video_editor_screen.dart",
     "features/moves/video_editor/simplified_video_editor_screen.dart"),
    ("features/video_editor/simplified_video_editor_screen_previews.dart",
     "features/moves/video_editor/simplified_video_editor_screen_previews.dart"),
    ("features/video_editor/trim_timeline_math.dart",
     "features/moves/video_editor/trim_timeline_math.dart"),
    ("features/video_editor/video_edit_geometry.dart",
     "features/moves/video_editor/video_edit_geometry.dart"),
    ("features/video_editor/video_editor_controller.dart",
     "features/moves/video_editor/video_editor_controller.dart"),
    ("features/video_editor/video_editor_screen.dart",
     "features/moves/video_editor/video_editor_screen.dart"),
    ("features/video_editor/video_editor_screen_previews.dart",
     "features/moves/video_editor/video_editor_screen_previews.dart"),
    # --- instax_viewer sub-feature ---
    ("features/instax_viewer/instax_video_card.dart",
     "features/moves/instax_viewer/instax_video_card.dart"),
    ("features/instax_viewer/instax_viewer_screen.dart",
     "features/moves/instax_viewer/instax_viewer_screen.dart"),
    ("features/instax_viewer/instax_viewer_screen_previews.dart",
     "features/moves/instax_viewer/instax_viewer_screen_previews.dart"),
    # --- combos cluster: screens ---
    ("features/combos/combos_screen.dart",
     "features/combos/screens/combos_screen.dart"),
    ("features/combos/combos_screen_previews.dart",
     "features/combos/screens/combos_screen_previews.dart"),
    ("features/combos/plan_combo_flow.dart",
     "features/combos/screens/plan_combo_flow.dart"),
    ("features/combo_detail/combo_detail_screen.dart",
     "features/combos/screens/combo_detail_screen.dart"),
    ("features/combo_detail/combo_detail_screen_previews.dart",
     "features/combos/screens/combo_detail_screen_previews.dart"),
    ("features/create_combo/create_combo_screen.dart",
     "features/combos/screens/create_combo_screen.dart"),
    ("features/create_combo/create_combo_screen_previews.dart",
     "features/combos/screens/create_combo_screen_previews.dart"),
    # --- combos cluster: widgets ---
    ("features/combo_detail/widgets/jot_composer.dart",
     "features/combos/widgets/jot_composer.dart"),
    ("features/combo_detail/widgets/journal_list.dart",
     "features/combos/widgets/journal_list.dart"),
    ("features/combo_detail/widgets/library_video_picker_sheet.dart",
     "features/combos/widgets/library_video_picker_sheet.dart"),
    ("features/combo_detail/widgets/status_tag.dart",
     "features/combos/widgets/status_tag.dart"),
    # --- domain models (clear single owners) ---
    ("core/models/move_creation.dart",
     "features/moves/domain/move_creation.dart"),
    ("core/models/move_archive_reason.dart",
     "features/moves/domain/move_archive_reason.dart"),
    ("core/models/move_detail_caption.dart",
     "features/moves/domain/move_detail_caption.dart"),
    ("core/models/pose_frame.dart",
     "features/moves/domain/pose_frame.dart"),
    ("core/models/pose_joint.dart",
     "features/moves/domain/pose_joint.dart"),
    ("core/models/library_sort.dart",
     "features/moves/domain/library_sort.dart"),
    ("core/models/library_month_sections.dart",
     "features/moves/domain/library_month_sections.dart"),
    ("core/models/library_date_line.dart",
     "features/moves/domain/library_date_line.dart"),
    ("core/models/library_category_activity.dart",
     "features/moves/domain/library_category_activity.dart"),
    ("core/models/add_flow_order.dart",
     "features/moves/domain/add_flow_order.dart"),
    ("core/models/combo_stats.dart",
     "features/combos/domain/combo_stats.dart"),
]

# Sort by descending old length so more-specific paths win over less-specific.
REPLACEMENTS.sort(key=lambda r: -len(r[0]))


def rewrite_file(path):
    with open(path, "r", encoding="utf-8") as f:
        src = f.read()
    out = src
    for old, new in REPLACEMENTS:
        old_tok = f"package:breakdex/{old}"
        new_tok = f"package:breakdex/{new}"
        out = out.replace(old_tok, new_tok)
    if out != src:
        with open(path, "w", encoding="utf-8") as f:
            f.write(out)
        return True
    return False


def main():
    changed = 0
    scanned = 0
    for base in ("lib", "test"):
        base_path = os.path.join(ROOT, base)
        if not os.path.isdir(base_path):
            continue
        for dirpath, _dirs, files in os.walk(base_path):
            # Skip generated/tooling dirs we don't want to touch.
            if ".dart_tool" in dirpath:
                continue
            for name in files:
                if not name.endswith(".dart"):
                    continue
                scanned += 1
                if rewrite_file(os.path.join(dirpath, name)):
                    changed += 1
    print(f"scanned={scanned} changed={changed}")


if __name__ == "__main__":
    main()
