# 2026-03-12T13:50:37.841938400
import vitis

client = vitis.create_client()
client.set_workspace(path="software")

platform = client.create_platform_component(name = "microblaze_platform",hw_design = "$COMPONENT_LOCATION/../../hardware/FractalProject/microblaze_design_wrapper.xsa",os = "standalone",cpu = "microblaze_0",domain_name = "standalone_microblaze_0")

platform = client.get_component(name="microblaze_platform")
domain = platform.get_domain(name="standalone_microblaze_0")

status = domain.set_config(option = "os", param = "standalone_stdin", value = "mdm_1")

status = domain.set_config(option = "os", param = "standalone_stdout", value = "mdm_1")

comp = client.create_app_component(name="microblaze_app",platform = "$COMPONENT_LOCATION/../microblaze_platform/export/microblaze_platform/microblaze_platform.xpfm",domain = "standalone_microblaze_0")

status = platform.build()

status = platform.build()

comp = client.get_component(name="microblaze_app")
comp.build()

status = platform.build()

comp.build()

status = platform.build()

status = platform.build()

comp.build()

