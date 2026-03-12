# fractal-project

![alt text](mandelbrot_scatter.png)

## Export project to GIT

Execute in tcl console:

```tcl
cd C:/tom-ws/fractal-project/hardware
set proj_file FractalProject.tcl
write_project_tcl -no_copy_sources -use_bd_files -force $proj_file
```

## Restore vivado from project TCL git

```zsh
vivado -mode batch -source FractalProject.tcl
```
