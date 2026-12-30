# MIRA

**Medical Imaging and Research Assistant**

A MATLAB desktop viewer for inspecting 3D and 4D CT, drawing contours and tracking landmarks across respiratory phases.

[User guide](GUIDE.md) · Version 0.12 · Research prototype

## Try it with synthetic data

Download the repository, unzip it and open the folder containing `MIRA.m` in MATLAB. Run the following command.

```matlab
MIRA
```

MATLAB R2022a or later is recommended. The demo and manual drawing use base MATLAB. Install Image Processing Toolbox for DICOM, NIfTI and interpolation tools. No GPU is required.

To open a workspace array, use `MIRA(V)` with dimensions `[row, column, slice]` or `[row, column, slice, frame]`. For a quick ten-frame example, try this synthetic moving sphere.

```matlab
[x,y,z] = meshgrid(-64:63,-64:63,-32:31);
V = zeros(128,128,64,10,'single');
for t = 1:10
    offset = 10*sin(2*pi*(t-1)/10);
    V(:,:,:,t) = single(x.^2 + y.^2 + (z-offset).^2 <= 18^2);
end
MIRA(V)
```

Press Space to play. Array inputs carry no spatial calibration or HU metadata. Verify spacing, orientation and intensity calibration before measuring.

## Controls

| Mode | Action | Result |
| --- | --- | --- |
| Browse | Left / right or scroll | Change slice |
| Browse | Up / down | Cycle through frames |
| Browse | 1 / 2 / 3 | Switch axial, sagittal and coronal views |
| Browse | Drag or click − / + | Pan or zoom the main view |
| Browse | Click the percentage | Reset zoom and recenter |
| Contour | Scroll over the main image | Change brush radius |
| Contour | Draw a closed stroke | Fill the enclosed area |
| Landmark | Click the main image | Place a point |
| Editing | Esc | Cancel a stroke or return to Browse |

Use **+ ROI** or **+ Points** to append annotations to the current frame. Confirm that the grids and phases match before importing. Saving a project includes image data.

## Checks

Run `MIRATest` for basic regression checks, `MIRAUITest` for the interface and `MIRACineTest` for frame navigation and playback. These tests use synthetic data.

## Data handling

For research and education only. This software has not been validated for diagnosis or treatment planning. Load only trusted files and plugins. Keep scans, annotations, project files, exports and identifiable screenshots outside the repository. Use synthetic data in issue reports.
