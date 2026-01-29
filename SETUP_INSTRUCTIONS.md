# SimulationConfig Setup Instructions

## Overview
SimulationConfig is now a singleton Node that allows runtime adjustment of simulation parameters.


## Usage

### Accessing the Config
```gdscript
# SimulationConfig is an autoload singleton - access it directly:

# Use scaling functions:
var scaled_distance = SimulationConfig.scale_distance(149.6e6)  # 1 AU in km
var scaled_mass = SimulationConfig.scale_mass(5.972e24)  # Earth mass in kg

# Access variables:
var current_time_scale = SimulationConfig.time_scale
```

### Changing Parameters at Runtime
```gdscript
# Change distance scale (1:500,000 instead of 1:1,000,000)
SimulationConfig.set_distance_scale(0.000002)

# Change time scale (simulation runs 1000x faster)
SimulationConfig.set_time_scale(1000.0)

# Reset to defaults
SimulationConfig.reset_to_defaults()
```

### Example: UI Controls
```gdscript
# In a UI script:
func _on_time_scale_slider_changed(value: float):
	SimulationConfig.set_time_scale(value)

func _on_distance_scale_input_submitted(text: String):
	var new_scale = text.to_float()
	SimulationConfig.set_distance_scale(new_scale)
```

## Important Notes

- **SimulationConfig must be loaded BEFORE Solar_System in the scene tree**
- The singleton is initialized in `_ready()`, so access it via `@onready` or after `_ready()` is called
- Changing `distance_scale` at runtime will NOT update already-created bodies (only new ones)
- Changing `time_scale` affects all simulation speed immediately
