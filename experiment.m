%% ERP MMN Stimulus Presentation Script (Oddball Paradigm)
% Author: Zhenli Chen
% Date: 2025-12-23

clear; clc; close all;
AssertOpenGL;


subID = input('请输入被试编号: ', 's');
blockID = input('请输入区块编号 (1-锐音, 2-钝音): '); 

std_prob = 0.85;        % 标准刺激概率
dev_prob = 0.15;        % 偏差刺激概率
total_trials = 600;     % 每个Block总试次数
min_std_between = 2;    % 偏差刺激间最少间隔2个标准刺激
initial_std_count = 10; % 开头连续播放10个标准刺激
isi_range = [0.350, 0.650]; % ISI 随机范围 (s)


if blockID == 1
    [wav_std, fs] = audioread('su.wav');   % 标准刺激
    [wav_dev, ~] = audioread('sou.wav');  % 偏差刺激
else
    [wav_std, fs] = audioread('ku.wav');
    [wav_dev, ~] = audioread('kou.wav');
end


stim_sequence = [];
% 开头的10个标准刺激
stim_sequence = ones(1, initial_std_count); 

% 生成剩余序列 (1代表Std, 2代表Dev)
remaining_trials = total_trials - initial_std_count;
others = [];
dev_count = round(total_trials * dev_prob);
std_count_rem = remaining_trials - dev_count;

% 确保 Deviant 间隔
temp_list = [ones(1, std_count_rem), 2*ones(1, dev_count)];
valid_seq = false;
while ~valid_seq
    temp_list = temp_list(randperm(length(temp_list)));
    idx = find(temp_list == 2);
    if all(diff(idx) > min_std_between)
        valid_seq = true;
    end
end
stim_sequence = [stim_sequence, temp_list];



InitializePsychSound(1);
pahandle = PsychPortAudio('Open', [], 1, 1, fs, 2);
PsychPortAudio('Volume', pahandle, 0.5);

% 预装载内存
buffer_std = PsychPortAudio('CreateBuffer', [], [wav_std'; wav_std']);
buffer_dev = PsychPortAudio('CreateBuffer', [], [wav_dev'; wav_dev']);


fprintf('准备就绪。请被试观看纪录片。\n按任意键开始播放语音...\n');
KbWait;
WaitSecs(2); % 缓冲

for i = 1:length(stim_sequence)
    
    % 选择刺激并打标记 (Trigger)
    if stim_sequence(i) == 1
        current_buffer = buffer_std;
        trigger_code = 10; % 标准刺激标记
    else
        current_buffer = buffer_dev;
        trigger_code = 20; % 偏差刺激标记
    end
    
    % 载入 Buffer
    PsychPortAudio('FillBuffer', pahandle, current_buffer);
    
    % 播放音频
    tStart = PsychPortAudio('Start', pahandle, 1, 0, 1);
    
    % --- 发送 Parallel Port Trigger (打标) ---
  
    fprintf('Trial %d: Stimulus %d played at %.4f\n', i, stim_sequence(i), tStart);
    
    % 播放完成后停止
    PsychPortAudio('Stop', pahandle, 1);
    
    % --- ISI 抖动控制 ---
    current_isi = isi_range(1) + (isi_range(2)-isi_range(1))*rand();
    WaitSecs(current_isi);
    
    [keyIsDown, ~, keyCode] = KbCheck;
    if keyIsDown && keyCode(KbName('ESCAPE'))
        break;
    end
end


PsychPortAudio('Close', pahandle);
fprintf('Block 结束。\n');