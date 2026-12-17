uniform sampler2D coast_distance_field : repeat_disable, filter_linear;
uniform vec2 coast_grid_origin;
uniform vec2 coast_grid_size=vec2(1.);
uniform float coast_grid_step=4.;
float coast_distance(vec2 point){
 vec2 p=(point-coast_grid_origin)/coast_grid_step;
 if(any(lessThan(p,vec2(0.))) || any(greaterThan(p,coast_grid_size-vec2(1.)))) return -64.;
 return textureLod(coast_distance_field,(p+.5)/coast_grid_size,0.).r;
}
