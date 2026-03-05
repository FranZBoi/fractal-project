# 2026-03-05T14:07:20.659143
import vitis

client = vitis.create_client()
client.set_workspace(path="software")

platform = client.create_platform_component(name = "microblaze_fractal_platform",hw_design = "$COMPONENT_LOCATION/../../hardware/FractalProject/mb_design_wrapper.xsa",os = "standalone",cpu = "microblaze_riscv_0",domain_name = "standalone_microblaze_riscv_0")

comp = client.create_app_component(name="uart_tests_app",platform = "$COMPONENT_LOCATION/../microblaze_fractal_platform/export/microblaze_fractal_platform/microblaze_fractal_platform.xpfm",domain = "standalone_microblaze_riscv_0")

platform = client.get_component(name="microblaze_fractal_platform")
status = platform.build()

status = platform.build()

comp = client.get_component(name="uart_tests_app")
comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

status = platform.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

vitis.dispose()

