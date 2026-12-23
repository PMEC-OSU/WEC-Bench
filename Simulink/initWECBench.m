%% WEC-Bench initialization script 
clear; clc; close all;
addpath(genpath('utils'));
addpath(genpath('ExcelGains'));

%% choose profile data to load
load('Q1_profile.mat')

numPeriods = 10;
wavePeriod = 6.00;
GainTstep = numPeriods*wavePeriod;

%% Assign constants
Ts = 0.001;
CL = 13; % This needs to be set in EASII software and is limited by the drive current (Gold Oboe = 13A)
driveKt = 23.6; % +/-10% from motor datasheet
DUTKt = 8.51; % +/-10% from motor datasheet
sprocketPitchRadius = 0.0636651; % sprocket teeth 50 from datasheet
rampTime = 5;
tgName = 'performance4';
excelFile = 'Damping_20260309.xlsx';



ExcelGains = readtable(excelFile);
ExcelGains = table2array(ExcelGains);
ExcelLength = length(ExcelGains);
Damping = ExcelGains(:,2);
Stiffness = ExcelGains(:,1);

appName = 'WECBenchApp.mlapp';
buildDir = fullfile('C:','simulink_code');
mdlName = 'WECBench';
appDecimation = 200;
appDecimationAxes = 100;  % reduce info for real time plots

mdlInfo = Simulink.MDLInfo(mdlName);
mdlVersion = mdlInfo.ModelVersion;
disp('*** Open Simulink Model ***')
open_system(mdlName);

set_param(mdlName,'LoadExternalInput','on');
load_system(mdlName);

eniPath = fullfile(pwd,'EtherCAT/DriveAndDUTAndPAXML.xml');
set_param([mdlName,'/Initialization/EtherCAT Init'],'config_file',eniPath);
set_param(mdlName, 'RTWVerbose','off');

slbuild(mdlName)

allfigs = findall(0,'Type','figure');
app2handle = findall(allfigs,'Name','WECBench');
app2handle.delete
disp('*** Start user app ***')
run(appName)