clear; clc; close all

%% Full input parameters
input.dt = 0.001;  % sample period
input.step_duration = 30; % seconds
input.current_step_values = (-5:0.5:5)';
input.velocity_step_values = (-140:28:140)';
input.eCATInitTime = 10;
input.rampDuration = 5;
input.transition_time = 3;


%% Q1
input.name = 'Q1_profile';
input.current_step_values = (0:.5:5)';
input.velocity_step_values = (0:28:140)';
generate_profiles(input)

%% Q2
input.name = 'Q2_profile';
input.current_step_values = (0:-.5:-5)';
input.velocity_step_values = (0:28:140)';
generate_profiles(input)

%% Q3
input.name = 'Q3_profile';
input.current_step_values = (0:-.5:-5)';
input.velocity_step_values = (0:-28:-140)';
generate_profiles(input)

%% Q4
input.name = 'Q4_profile';
input.current_step_values = (0:.5:5)';
input.velocity_step_values = (0:-28:-140)';
generate_profiles(input)

function generate_profiles(input)

dt = input.dt;
step_duration = input.step_duration;
current_step_values = input.current_step_values;
velocity_step_values = input.velocity_step_values;
eCATInitTime = input.eCATInitTime;
rampDuration = input.rampDuration;
transition_time = input.transition_time;
name = input.name;

% ethercat intialization wait time
zero_data = zeros(eCATInitTime./dt,1);

% intial ramps from zero to starting value
init_t_ramp = 0:dt:rampDuration-dt;
init_time_ramp = seconds(init_t_ramp);
init_current_ramp = (current_step_values(1) * smoothramp(0,rampDuration,init_t_ramp))';
init_velocity_ramp = (velocity_step_values(1) * smoothramp(0,rampDuration,init_t_ramp))';

% current steps
t_steps = 0:dt:length(current_step_values)*step_duration-dt;
step_amplitude = current_step_values(2)-current_step_values(1);
cur_steps = step_amplitude * floor(t_steps/step_duration) + current_step_values(1);
cur_steps = smoothdata(cur_steps,'gaussian',transition_time/dt)';

% velocity steps
vel_step_dur = t_steps(end)+2*rampDuration+dt;
t_vel_steps = 0:dt:length(velocity_step_values)*vel_step_dur-dt;
step_amp = velocity_step_values(2)-velocity_step_values(1);
velocity_steps = step_amp * floor(t_vel_steps/vel_step_dur) + velocity_step_values(1);
velocity_steps = smoothdata(velocity_steps,'gaussian',transition_time/dt)';
final_ramp_down = (velocity_step_values(end) * -smoothramp(0,rampDuration,init_t_ramp) + velocity_step_values(end))';
velocity_steps((end-length(final_ramp_down)+1:end)-rampDuration/dt) = final_ramp_down;
velocity_steps(end-rampDuration/dt:end) = zeros(length(velocity_steps(end-rampDuration/dt:end)),1);

t_vel_steps = 0:dt:length(velocity_steps)*dt-dt;

% transition ramp
t_ramp = 0:dt:2*rampDuration-dt;
time_ramp = seconds(t_ramp);
current_ramp = 2*current_step_values(1) * smoothramp(0,2*rampDuration,t_ramp)' + current_step_values(end);

% current steps plus transition ramp
cur_trans = [cur_steps ; current_ramp];
t_cur_trans = (0:dt:length(cur_trans)*dt-dt)';

% repeat for number of velocity values
current_steps = repmat(cur_trans,length(velocity_step_values),1);
final_ramp_down = (current_step_values(end) * -smoothramp(0,rampDuration,init_t_ramp) + current_step_values(end))';
current_steps((end-length(final_ramp_down)+1:end)-rampDuration/dt) = final_ramp_down;
current_steps(end-rampDuration/dt:end) = zeros(length(current_steps(end-rampDuration/dt:end)),1);

t_current = (0:dt:length(current_steps)*dt-dt)';

current = [zero_data ; init_current_ramp ; current_steps];
velocity = [zero_data ; init_velocity_ramp ; velocity_steps];
time = (0:dt:length(current)*dt-dt)';

current_profile = timetable(seconds(time),current);
velocity_profile = timetable(seconds(time),velocity);
save(['utils\',name,'.mat'],'current_profile','velocity_profile')

dd_current = gradient(gradient(current,time),time);
dd_velocity = gradient(gradient(velocity,time),time);


figure
yyaxis left
plot(time,dd_current)
ylabel('second derivative of current')
grid on
xlim([0 100])
yyaxis right
plot(time,dd_velocity)
ylabel('second derivative of velocity')
grid on
xlim([0 100])

figure
subplot(3,1,1)
plot(t_steps,cur_steps)
grid on
subplot(3,1,2)
plot(t_ramp,current_ramp)
grid on
subplot(3,1,3)
plot(t_cur_trans,cur_trans)
grid on

figure
subplot(2,1,1)
yyaxis left
plot(current_profile.Time,current_profile.current)
grid on
ylabel('current (A)')
yyaxis right
plot(velocity_profile.Time,velocity_profile.velocity)
ylabel('RPM')
grid on
subplot(2,1,2)
yyaxis left
plot(time,current)
grid on
ylabel('current (A)')
xlim([0 100])
yyaxis right
plot(time,velocity)
ylabel('RPM')
grid on
xlim([0 100])

sgtitle('WEC-Bench Profile Signals')

end

function y = smoothramp(edge0,edge1,x)
t = min(max((x-edge0) ./ (edge1 - edge0), 0), 1);

y = t.^2 .* (3 - 2 .* t);
end

