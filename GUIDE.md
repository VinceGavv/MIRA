# MIRA user guide

MIRA 0.12 runs locally in desktop MATLAB. Use only authorized data and trusted files. This research prototype has not been validated for clinical decisions.

## Start with the demo

Open the folder containing `MIRA.m` and run `MIRA`. The built-in synthetic volume lets you practice drawing without loading a scan. For a moving test volume, use the [ten-frame example](README.md#try-it-with-synthetic-data).

1. In **Browse**, click the anatomy you want to inspect. Click a view title to bring that plane into the main view.
2. Select **Contour** and draw a loop with **Round brush**. Release to fill it. Try drawing another loop on the same slice.
3. Press **B** to browse again. Scroll to another slice, then switch back to check the contour.
4. Choose **Landmark** and click the main image to place a point. Use **Save project** to keep the image and annotations together.

If MATLAB starts an unexpected copy, close the viewer and run `which MIRA -all` to check your path.

## Navigate and edit

| Control | Action |
| --- | --- |
| B / C / L | Browse, Contour or Landmark |
| T / H | Toggle the sidebar or open help |
| 1 / 2 / 3 | Select axial, sagittal or coronal as the main plane |
| Left / right | Step through slices and stop at the ends |
| Up / down | Advance or reverse time with wraparound |
| Space | Play or pause the sequence |
| Frame field | Enter a frame number and press Return |
| Drag in Browse | Pan the main image |
| Top bar minus / plus | Zoom about the view center from 100% to 1600% |
| Zoom percentage | Recenter and return to 100% |
| Scroll | Change slices in Browse or adjust the round brush on the main image |
| Ctrl/Cmd + Z / Shift + Ctrl/Cmd + Z | Undo or redo an edit |
| Ctrl/Cmd + S | Save the project |
| Esc | Cancel the current stroke or leave editing mode |

Editing pauses playback and locks navigation. Return to Browse before moving the image. If a dropdown or slider has focus, click the image in Browse before using shortcuts. Changing planes resets zoom but keeps the selected location. All planes share the same annotations.

A 3D scan stays at frame 1. Changing frames preserves the view and intensity window. Each frame has its own masks, landmarks and undo history. An empty frame stays empty until you annotate it.

## Open an image

### MAT or workspace array

Use **Open MAT** for a saved project or a regular MAT file. Choose the volume by name, dimensions and data type. You can navigate structure fields and select an individual cell. A fourth dimension represents time. The selected top-level variable loads into memory in full. Separate 2D arrays are not assembled into a stack.

For a workspace array, run `MIRA(V)` with dimensions `[row, column, slice, frame]`. Omit the final dimension for 3D.

- During MAT import, use axis order `1 2 3` for row, column, slice. Use `2 3 1` for slice, row, column. Flip settings follow the resulting display order.
- Enter spacing in millimeters in the original array order during import. Later, **Spacing** uses displayed row, column and slice order. Slice spacing is the distance between adjacent slice centers. Changing it adjusts display proportions without resampling.
- Leave unknown spacing blank. The viewer uses voxel units and omits physical volume. Ordinary MAT arrays lack verified patient orientation and origin. Plane names follow your axis selection. NIfTI export requires a spatial transform.
- Check memory before opening a long sequence. Each ROI uses a full logical volume. A single 512 by 512 by 136 mask takes about 34 MiB. Rendering, conversion, history and saving may require additional memory.

### NIfTI and DICOM

**NIfTI** accepts scalar 3D or 4D NIfTI-1 files with millimeter units and a valid sform or qform. The reader prefers sform and applies file intensity scaling. Verify the resulting units.

**DICOM** scans one folder of conventional single-frame CT images. Choose the series by UID. The reader sorts images by position, checks geometry and applies per-slice rescaling. Verify slice count, spacing and anatomical landmarks because damaged or missing files may leave gaps. Enhanced multiframe CT, gantry tilt, irregular spacing and RTSTRUCT are unsupported.

For supported axis-aligned patient geometry, the axial image shows patient right on screen left and anterior at the top. Side views show the head at the top. Verify orientation against known markers before interpreting results.

### Window and intensity

Enter **LOW** first and **HIGH** second. For width W and level L, use L minus W/2 and L plus W/2. Hover over a view to read one-based X (column), Y (row), Z (slice), intensity and available HU values.

For MAT and NIfTI, **HU calibration** uses `HU = slope * intensity + offset`. Leave calibration blank when unknown. Enter 1 and 0 only for verified HU data. Calibration affects display and statistics while preserving source values. For conventional DICOM CT, verify that the rescaled output represents HU.

## Add existing annotations

Open the base image and select the correct frame first. **+ ROI** appends structures and **+ Points** appends landmarks. Use a separate window for another CT. Verify subject, orientation, origin, spacing and phase independently. Equal dimensions alone cannot establish alignment.

- Import project masks, ROI MAT files, NIfTI labels or recognized MAT mask fields. For a standard label map, use zero background and up to 256 nonzero, finite, nonnegative integer labels. Confirm that the input is a segmentation. A low-intensity-range scan can also pass a numeric label check.
- Ordinary 4D masks contribute the selected phase only. Duplicate names receive unique suffixes. Adding a structure is outside the stroke undo history.
- For a MAT file containing `handles.image4d` and `mask_from_contours`, choose **Image + contours**. Use **Choose field** to load one field independently.
- **Static overlay** displays the union of nonzero voxels as a yellow reference across all frames. Toggle it with **Static reference**. It does not follow motion or enter editable ROI statistics and mask exports.
- Use **Assign frame** only when the source phase is known. An exact match between a stored image and a frame gives a candidate phase, without establishing the provenance of the contours. Keep the original MAT file.
- **Label IDs** separates equal values. **Bit flags** separates individual bits and preserves overlaps. Bit 1 is the least significant bit. A uint64 type alone cannot distinguish these encodings. For recognized packed `mask_from_contours` and `contour_masks`, dimension four groups structures in sets of 64. Inspect the selected names and colors.
- Closed edges can be rasterized using `viewdir` and `sliceno` on the source grid. Time-dependent edges use `image_num`. Even-odd filling may change boundary pixels. Review the result. Open curves, mixed views, centerlines and incomplete records cannot be reconstructed automatically.
- For `landmark_data` or `handles.landmarks`, confirm frame and field order (ID, row, column, slice). Coordinates round to the nearest voxel.

## Draw and refine an ROI

The round brush paints a solid disk and fills the area swept during a drag. Scroll or use the bracket keys to change the radius from 1 to 30 in millimeters or voxel units. Side views update on release.

| Stroke | Result in automatic mode |
| --- | --- |
| Start inside and move out | Expand the ROI |
| Start outside and cross into the ROI with an open stroke | Erase the overlap |
| Stay outside without touching the ROI | Add a separate region |
| Close a loop | Fill the enclosed area on release |

A closed stroke takes priority over automatic erasing. Use **Always erase** for a deliberate cut. Use **Always add** to connect several strokes. One undo removes the stroke and its fill together. **Freehand outline** joins the ends on release and ignores the brush radius.

Use the adjacent-slice copy buttons to merge a neighboring contour. For **Interpolate**, choose an empty slice between two annotated slices with square in-plane pixels. Review every generated slice.

## Analysis tools

Choose a category in Browse, select an action and click **Open tool**.

| Category | Workflow |
| --- | --- |
| Measure | Click two points for distance or a line profile. Click three for an angle with the vertex second. Press Return to finish a polygon. Export pairwise landmark distances as CSV. |
| Image analysis | Inspect a histogram or calculate ROI and axial slice statistics. Thresholding creates a new ROI from an inclusive intensity interval. |
| Compare | Load an aligned volume B and scroll in sync with A. Inspect checkerboard, blend, red/cyan or B minus A. Red indicates positive differences. The difference scale changes per slice. An empty active ROI on a slice selects the whole slice for statistics. |
| Segmentation | Import masks, duplicate structures or create union, intersection and A minus B. In comparisons, red marks A only, cyan B only and white the overlap. |
| Motion | View aligned 4D arrays or in-plane displacement arrows. Supply a field shaped [row, column, slice, 3] with column, row and slice displacements in voxels. Align inputs before loading. |
| Research | Run a trusted local plugin and inspect its result alongside the input. |

For **Five ROI phantom**, select the center, radius, offset and slice range. Verify all five disks lie in uniform material throughout the chosen range. Locations stay fixed across slices. Export the raw sample standard deviations by region and slice.

For **2D noise spectrum**, select opposite corners of a patch at least 16 by 16 pixels. The tool removes a fitted plane, applies a 2D Hann window and normalizes by pixel area and window energy. Use the log power plot for exploration. Estimating a representative noise power spectrum requires multiple samples.

HD95 and ASSD use the 95th percentile and mean of pooled bidirectional nearest-surface distances. The calculation uses six-connected surface voxel centers without area weighting. Large masks may yield NaN distances without Statistics and Machine Learning Toolbox. Dice remains available.

## Local plugins

Place a trusted function in `Plugins` with matching file and function names beginning with `CLP_`. The plugin runs synchronously with normal MATLAB permissions. Review code before running it. The included identity plugin returns its input unchanged.

```matlab
function B = CLP_MyTool(A, context)
    B = A;
end
```

A single-input function is also supported. A is a single-precision 3D display array in row, column and slice order. Calibrated inputs already contain HU. Return a finite real array on the same grid and in the same units.

| Context field | Meaning |
| --- | --- |
| valuesUnit | Intensity units |
| spacing, unit | Display spacing in row, column, slice order and its unit |
| roi | Active logical mask |
| xyz | One-based column, row, slice location |
| plane, index | Axial (1), sagittal (2) or coronal (3) and slice number |

Try **Test plugin interface**. The identity result should have zero RMSE. **Synthetic pair demo** and **Motion demo** provide additional examples without patient data.

## Save and verify

- **Save project** stores image data, geometry, calibration and annotations across all frames. Reopen through **Open MAT**. Selection, view and undo history reset. Save frequently under a new name. There is no autosave.
- **Mask .nii** writes the current ROI as a binary uint8 image for the current frame. Landmarks are excluded. Use a new filename. Check the exported mask against the source in an independent viewer for orientation, slice order and extent.
- **ROI MAT** includes masks, names, colors, landmarks, spacing and available spatial metadata for the current frame. It omits source pixels. Use `masks{1}` for the first structure. Landmark `indexIJK` uses one-based source indices. When available, `affineRAS * [i-1; j-1; k-1; 1]` gives the voxel center in RAS millimeters. Ordinary MAT inputs leave patient-space fields empty.
- **Save B as MAT** stores the comparison result in display order with volume, spacing and units. It omits full patient geometry. Save before closing the comparison window.

Keep restricted data, project files and results on authorized systems and outside the source repository. Compressed inputs may use temporary storage.
