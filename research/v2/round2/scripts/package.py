"""Create a compact, self-contained Chinese review and integrity-checked feedback ZIP."""
import csv,hashlib,json,os,re,shutil,subprocess,sys,zipfile
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[4]; SRC=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'research/v2/round2/models'))
from communication import table
from audit import sha

def records(path):return list(csv.DictReader(path.open()))
def git(*args):return subprocess.check_output(['git',*args],cwd=ROOT,text=True).strip()
def num(n):return f'{int(n):,}'
def f(v,places=2):return f'{float(v):.{places}f}' if v not in ('',None,'NA','NOT_IN_REPORT') else 'NA'

def assemble(run):
 hand=run/'handoff'; stage=hand/'package'; hand.mkdir(exist_ok=True);stage.mkdir(exist_ok=True)
 if (hand/'DSM_V20_Round2_Feedback.zip').exists():
  existing=hand/'DSM_V20_Round2_Feedback.zip'
  with zipfile.ZipFile(existing) as z:assert z.testzip() is None
  assert sha(existing)==(hand/'DSM_V20_Round2_Feedback.zip.sha256').read_text().split()[0]
  print(existing,sha(existing),existing.stat().st_size);return
 alignment=records(run/'alignment.csv');cases=records(run/'cases.csv');assert len(cases)==len(alignment)==16 and all(x['status']=='PASS' for x in cases+alignment)
 ac={k:sum(int(x[k]) for x in alignment) for k in ('accepted','advances','payload','fill','compared_bits','payload_bits','stall_cycles','reset_discard','inflight','d3_state_values','d2_values','scalar_carries')};assert ac['payload']+ac['reset_discard']+ac['inflight']==ac['accepted']
 ppa=records(run/'ppa.csv');P={x['candidate']:x for x in ppa};base=float(P['A0']['area_um2']);step=records(run/'step_summary.csv');dem=records(run/'dem_summary.csv');comm=records(run/'all_communication_cases.csv');clip=records(run/'clip_stats.csv');
 def step_row(b,r,s,scope='fixed_gain_match'):
  return next(x for x in step if x['bw']==str(b) and x['rms']==str(r) and x['candidate']==str(s) and x['scope']==scope and x['split']=='holdout')
 def ppa_dec(c):return 'SYNTHESIZED_DC' if P[c]['status']=='SYNTHESIZED_DC' else 'HOLD'
 reductions={k:100*(1-float(P[k]['area_um2'])/base) for k in ('K2','K4','B1G8')};delta_b=100*(1-float(P['B1G8']['area_um2'])/float(P['K4']['area_um2']))
 chosen={(20,4500):5120,(20,6500):5120,(100,4500):6144,(100,6500):5120}
 decisions=[]
 def decision(d,c,b,ref,st,why,evidence,primary=''):
  decisions.append(dict(direction=d,candidate=c,working_range=b,strongest_reference=ref,decision=st,primary=primary,reason=why,evidence=evidence))
 decision('X1','A0','all','frozen product','GO','Retain baseline; 16 product UVM and full-cycle oracle PASS','REAL_RTL')
 decision('X1','A1opt_tool','all','A0','HOLD' if P['A1opt_tool']['status']!='SYNTHESIZED_DC' else 'NO-GO','Tool-only retiming experiment; no validated incremental benefit or formal cycle proof','SYNTHESIZED_DC_OR_HOLD')
 decision('X1','K0 source control','all','A0','HOLD','Source-equivalent matrix schedule with simplified controls; no independent candidate RTL comparison','SYNTHESIZED_DC')
 for c in ('K1','K3','K8','B0','B1G4'):decision('X1',c,'all','K4/B1G8','HOLD','K/parallel model exact; G4 has actual RTL but no matched mapped comparison; no observed stronger PPA','RTL_D1_CYCLE_MODEL'+(' + REAL_RTL' if c=='B1G4' else ''))
 decision('X1','K2','all','K4','HOLD',f'Actual one-branch area reduction {reductions["K2"]:.2f}%, K4 is smaller; retain as timing fallback','REAL_RTL + SYNTHESIZED_DC')
 decision('X1','K4','all','A0/K2','CONDITIONAL',f'Actual scope area reduction {reductions["K4"]:.2f}%, strict output comparison passes; hold and matched activity remain open','REAL_RTL + SYNTHESIZED_DC','secondary X candidate')
 decision('X1','B1G8','all','K4','CONDITIONAL',f'Actual branch-area improvement {delta_b:.2f}% against K4 with positive setup slack; hold and activity open','REAL_RTL + SYNTHESIZED_DC','primary X candidate')
 decision('X2','C0','all','independent direct','HOLD','Exact arithmetic, independent split cost not mapped in complete core','RTL_D1_MODEL')
 decision('X2','C1','all','K4/B1G8 independent','HOLD','Exact shared prefix, no integrated improvement proven','RTL_D1_MODEL')
 decision('X2','C2 generic isolated','G4/G8; all STEP','same group independent','NO-GO','Directed actual SV exact; standalone group mapped area increases; no demonstrated matched activity saving','RTL_D1_MODEL + REAL_RTL + SYNTHESIZED_DC')
 for b in (20,100):
  for r in (2800,4500,6500):
   for s in (6144,5120,4096):
    x=step_row(b,r,s); keep=chosen.get((b,r))==s; q=x['threshold_matched_subset']=='True'; st='CONDITIONAL' if keep else 'HOLD' if q else 'NO-GO';decision('S',str(s),f'{b}MHz RMS{r}', '7168 fixed and matched gain-only',st,f"matched {x['matched']}/{x['n']}; median fit change {f(x['p50_error_change_pct'])}%; ACLR P10 Δ {f(x['p10_aclr_delta_db'])} dB; physical mask and config transition open",'RTL_D1_MODEL + REPRESENTATIVE_STEP_RTL','optional STEP scheduling' if keep else '')
   decision('S','7168',f'{b}MHz RMS{r}','existing default','GO' if r==2800 else 'GO','Product default retained; gain-only remains control','REAL_RTL')
 for a in ('YD','Y2','Y2BP','Y4'):
  xs=[r for r in dem if r['candidate']==a and r['split']=='holdout'];decision('Y',a,'all screened conditions','Y0 and strongest simple','NO-GO',f"Best median total-error change {min(float(x['p50_error_change_pct']) for x in xs):.3f}%, qualifying strata {sum(x['threshold_hypothetical']=='True' for x in xs)}/{len(xs)}; hypothetical PA model only",'REAL_D4_RTL_PLUS_CHANNEL_MODEL')
 decision('Y','physical channel/skew validation','hardware','actual PA','HOLD','No measured PA/channel or timing skew distribution','UNVERIFIED_HYPOTHESIS')
 table(stage/'decision.csv',decisions)
 # Dynamic report text builds from normalized evidence, not hand-transcribed tool estimates.
 lines=['# DSM V2.0 Round 2 可行性评审','',f'研究分支 `dsm_v2.0_research`，HEAD `{git("rev-parse","HEAD")}`，产品冻结参考 `7c787bbc`。本次只在已有独立工作树实施研究，未提交、未新建分支、未推送。','', '## 一、评审决定','',f'**主候选 B1-G8，备选 K4，均为 CONDITIONAL。** 实际同条件单支路双轴 DC 映射面积，B1-G8 比 K4 再降低 {delta_b:.2f}%，两者外部 valid/ready/数据逐拍一致。尚有 hold、活动功耗和全四路 ASIC 签核缺口。','', 'STEP 作为唯一可选算法，保留 7168 默认，20 MHz 中高幅优先 5120，100 MHz 中幅 6144、高幅 5120。低幅拒绝降低 STEP。C2 通用实现暂不晋级；四相 DEM 暂停 RTL 开发。到此停在 V2.0 评审，未启动 V2.1。','', '## 二、实际执行与证据分级','', '| 证据类型 | 本轮范围 |','|---|---|','| 真实 RTL 仿真 | VCS/UVM EF1 16/16，D0–D4，D1_pre FIFO；K2/K4/B1-G4/G8 四支路候选；C2 组级及四档现有 STEP RTL |','| 真实 RTL 输入驱动算法 | D1逐拍/整数模型、X1/X2、240 条 D0真实前端业务样本及固定增益 STEP 配对 |','| 合成输入仿真 | 内包自检 3,840 DEM、1,536 STEP、768 匹配功率记录，独立于本轮真实轨迹 |','| 实际综合及工具功耗 | 28nm DC 单支路双轴与组合组级；功耗为 DC vectorless，不是匹配 SAIF 功耗或测量 |','| 理论结构估算 | 加法节点、宽/窄级、映射前 bit positions，独立于实际面积 |','| 研究假设 | PA 通道增益/固定时偏，V2全芯片面积功耗、物理实现、板级测量和标准掩模仍待证明 |','', '内包及外包 SHA256 校验通过，`cases.py` 导出的 16 条与给定清单完全一致。Phase 0 的 147,240 次分支/轴/组对照及262,144输入组合是历史成果，不计入本轮。工具 VCS/DC V-2023.12-SP1，Python 3.12.13 / NumPy 2.5.5。','', '## 三、真实 EF1 UVM 及周期校准','',f'R01 无探针、带探针的向量哈希、UVM PASS 标记与结果一致。16 条正式选择用例均有退出码 0、UVM_ERROR=0、UVM_FATAL=0 和预期 PASS 标记。探针 D2 沿前采样修正及 R04 同沿异步复位修正后全量复测通过。D1_pre 二级插值输出 FIFO 额外重跑 16 条，与先前 D1/D2/D4 原始哈希相同。两次独立复跑 R01/R02 及留出集 D0/D1/D4 哈希一致。','',f'实际 D1 接受 **{num(ac["accepted"])} 字 / {num(ac["accepted"]*32)} 复样本**；bank 递归推进 {num(ac["advances"])} 次。D4 共同消费 {num(ac["payload"]+ac["fill"])} 字，其中有标签的输入有效载荷 {num(ac["payload"])} 字、初始填充 {num(ac["fill"])} 字。按真实有效握手比较 {num(ac["compared_bits"])} bit，其中标签有效载荷 {num(ac["payload_bits"])} bit；复位丢弃 {num(ac["reset_discard"])} 字，结束在途 {num(ac["inflight"])} 字，两者和已消费有效字严格等于 D1 接受数。另核对 {num(ac["d3_state_values"])} 项沿前/沿后 D3 前缀、V、反馈副本及控制值、{num(ac["d2_values"])} 项 D2 饱和值、{num(ac["scalar_carries"])} 个全长独立整数 carry。停顿 {num(ac["stall_cycles"])} 拍，稳定数据只消费一次。','', '| 用例 | AXIL | Seed | UVM/A0 | D1 字 | 填充/有效字 | D4 共同比较 bit |','|---|---:|---:|---|---:|---:|---:|']
 for r,a in zip(cases,alignment):lines.append(f"| {r['id']} {r['name']} | {r['axil']} | {r['seed']} | PASS/PASS | {a['accepted']} | {a['fill']}/{a['payload']} | {a['compared_bits']} |")
 lines+=['', 'R04 的最早差异为 cycle 292，异步 reset 与同一 posedge 时间戳重合，clocking block 的沿前引脚仍属旧 epoch，D3 post 已清零。修正为先检查沿前值，再应用 reset 事件，没有删除任何有效拍。D2 初次差异来自沿后组合值而非 RTL 饱和错误。旧差异、修复后数据及故障定位日志保留。按输入前缀截断测试得到 Q/STALL/SIGN 的短触发样本；GROUP 需更长的真实激励，最短已测试成功范围见 failures/minimized/results.csv。四种独立编译故障注入均触发真实 `DIFF word`/`Fatal`，VCS 此环境对 `$fatal` 可返回 0，所以以明确 fatal/差异且无 PASS 判定故障检测。','', '## 四、X1 流水与分层前缀','', 'K1/K2/K3/K4/K8、B0 doubling、B1-G4/G8 和 A0 在16条真实轨迹的调度模型中分别比较 627,968 bit，零差异。独立四支路 RTL 小核 K2/K4/B1-G4/B1-G8 采用 17 bit 模加、16 bit 独立反馈、窄补偿级和原 GT bridge；长随机及真实 20 MHz OFDM 回放包含 1/2/31/32/33/63/64/65 字、气泡、背压、复位及连续运行。两次小核测试分别比较 2,821,120 和 2,706,432 candidate-plane bit，零差异。候选提前更新内部反馈，外部延迟和 ready/valid 保持一致，内部 debug/DFT 状态不能直接视为等价。','', '| 方案 | 宽级/窄级 | 组合串联加法上界 | 源码变动 bit 位置（理论） |','|---|---:|---:|---:|']
 for x in records(run/'x1.csv'):lines.append(f"| {x['candidate']} | {x['wide_depth']}/{x['narrow_padding']} | {x['max_serial_adds']} | {num(x['variable_positions'])} |")
 lines+=['','原 A0 的 4,224 个常零位置解释与 Phase 0 映射 135,040 matrix DFF 对齐。K/B 候选使用单残差广播，概念上每轴 32 lane 加自身更新，原 A0 本地复制每 4 lane；物理扇出和布局仍须复核。源码位数不等于综合网表测量。','', '### 实际 28nm DC 同边界对比','', '单支路 I/Q + 原 raw bridge，TSMC28 RVT `ssg0p81vm40c`，4.571428 ns、0.5 ns I/O delay、0.450 ns setup uncertainty、0.080 ns hold uncertainty、0.015 load，ICG，pre-DFT，非完整顶层。DC `compile_ultra -no_autoungroup -gate_clock` + incremental。A1opt_tool 尝试工具 `-retime`，额外 K0 源码控制单独列。未做 min-library 多角落 hold repair、独立 PT 复核或 post-layout。','', '| 实际方案 | 状态 | 面积 µm² | 比 A0 降幅 | Seq cells | Setup slack ns | Hold 最差 ns/路径数 | DC vectorless dynamic mW |','|---|---|---:|---:|---:|---:|---|---:|']
 for k in ('A0','A1opt_tool','A1opt','K2','K4','B1G8'):
  x=P[k];red=100*(1-float(x['area_um2'])/base) if x['area_um2'] else None;lines.append(f"| {k} | {x['status']} | {f(x['area_um2'])} | {f(red)}% | {x['sequential_cells'] or 'NA'} | {f(x['setup_slack_ns'],3)} | {x['hold'] or 'NA'} / {x['hold_violating_paths'] or 'NA'} | {f(x['vectorless_dynamic_mw'],3)} |")
 lines+=['',f'B1-G8 实际面积较新 A0 下降 {reductions["B1G8"]:.2f}%，K4 下降 {reductions["K4"]:.2f}%，K2 下降 {reductions["K2"]:.2f}%。局部 DC setup 均有正裕量；QOR 仍有 hold 路径，只有 setup 探索结果。旧 Phase 0 106,040 µm² 单支路属于整芯片实例和不同优化边界，不用于百分比换算。DC vectorless 动态及 leakage 结果见 ppa.csv，未注入活动，不能报告能量/有效位置或功耗收益。','', '## 五、X2 饱和感知与共享','', '7168、6144、5120、4096 的四支路、65,536 全域输入分别验证，共 1,048,576 组合。C0/C1/C2 的 z、前缀和最终反馈/量化一致。C2 组级 SV G4/G8×四档实际比较 1,572,864 个前缀；组合独立与共享同端口随机比较 196,608 个位置。覆盖 rail 零修正、跨组及 active→inactive→active。240 个真实前端基准业务帧全部经过四档、G4/G8 共享对照；2×2 K4/B1-G8 独立/共享算法表精确通过，未合成完整共享候选。','', '严格复核历史 57.91%/57.46%：Phase 0 满幅随机为每轴 7,168 个已接受复样本的对应轴样本，至少一个分支严格越界 I=4,151/7,168，Q=4,119/7,168；IQ 联合至少一个轴 5,857/7,168。不是 4 倍分支点数分母。非零修正 I=4,085、Q=4,056；与 clipping 分开。','', '| 单轴 Group 实际组合局部综合 | independent µm² | C2 shared/isolated µm² | 面积变化 |','|---|---:|---:|---:|']
 for g in (4,8):
  a=P[f'G{g}_S0'];b=P[f'G{g}_S1'];change=100*(float(b['area_um2'])/float(a['area_um2'])-1) if a['area_um2'] and b['area_um2'] else None;lines.append(f"| G{g} | {f(a['area_um2'])} | {f(b['area_um2'])} | {f(change)}% |")
 lines+=['','低驱动 real D1 修正稀疏，高幅业务亦有稀疏性，但目前 C2 通用实现的组合面积明显较大。组级直方图乱序保留 I/Q 联合样本，相关性差别见 clip_stats.csv。没有真实门级活动证明隔离节能抵消成本，停止通用 C2 晋级；C0/C1 作为数学参照保留。','', '## 六、STEP、Frame Gain、PAPR、带宽','',f'六格各 8 筛选+32 独立留出共 240 基准真实 D0 帧；含训练、固定档增益、两档 gain-only 对照、应力及复跑共 {num(len(comm))} 次真实 frontend RTL 仿真，按真实 D4 检查 {num(sum(int(x["compared_bits"]) for x in comm))} bit。每个窗口 65,536 连续 RF 位置，实际连续性全部查验。6 格代表样本同时与冻结插值/增益/DPD Python Oracle 完整比较。D0=1.75 Gcomplex/s，二级 x2 后 7 Gcomplex/s，14 Gposition/s；20/100 MHz 研究频窗均可产生。保留 CP=448 source samples、8192 有效 D0 FFT 点、guard=448、尾部320、固定定时及一复标量校正。源星座/频点和量化 D0 参考可由 seed/npz 重建。实际采用的频窗是研究窗，未确认产品标准掩模，不宣称制式 EVM/ACLR 合格。','', '使用训练 seed 900–904 冻结各格 source scale 及 Q2.14 gain，筛选 1000–1007，留出 2000–2031。固定 STEP 输入和等功率两种对照，额外 7168 0.8 gain backoff 及 0.995 固定近等功率 gain-only；未匹配绝对差 >0.05 dB 全数保留。实际参数化旧 RTL 四档 STEP 在12条长同输入轨迹和8条选中固定增益留出轨迹逐位 PASS。','', '| 业务桶 | 候选 STEP | 匹配/32 | 校正误差相对变化 P50 | 最差侧 ACLR Δ P10 | 近匹配 7168 gain-only Δ P50 | 判定 |','|---|---:|---:|---:|---:|---:|---|']
 for b in (20,100):
  for r in (2800,4500,6500):
   s=chosen.get((b,r),6144);x=step_row(b,r,s);g=step_row(b,r,7168,'gain_only_near_match');lines.append(f"| {b} MHz/{r} | {s} | {x['matched']}/32 | {f(x['p50_error_change_pct'])}% | {f(x['p10_aclr_delta_db'])} dB | {f(g['p50_error_change_pct'])}% | {'CONDITIONAL' if r>2800 else 'NO-GO 降档'} |")
 lines+=['','在匹配子集上中高幅 STEP 改善明显高于近等功率的增益回退，低幅则降低 STEP 可能恶化噪声和邻带。0.8 增益回退在中高幅可改善误差，但通常降低主带约 1.8–1.94 dB，不能当等功率胜者。20 MHz 中高幅存在未匹配帧，完整配对表保留，冻结增益不再按留出帧修正。绝对杂散、两侧邻带、最差实例、PAPR、校正前后误差和不同 gain 见 step_pairs.csv/step_summary.csv；由于无已确认标准掩模或硬件配置切换验证，只接受可选算法的条件研究，不更改全局默认。','', '## 七、Y DEM 与通道假设','', '真实 A0 D4 连续序列及四个中高幅候选 STEP（由真实 D1、参数化 RTL 复核）执行 Y0/YD/Y2/Y2BP/Y4。逐位置 popcount 以及理想等权和和频谱一致；Y4 全 256 指针初始组合串并行、跨字状态对照通过。8 个筛选器件、32 个独立留出器件，每条件复用 2 个帧，包含增益 σ=0/0.1/0.5/1/2%、时偏 σ=0/0.5/1/2 ps，原始和去共模分别报告；使用完整周期窗频域精确相移。共模控制通过，1 ps 未取整。','',f'Y0 和选中 STEP 总计 {num(sum(1 for _ in (run/"dem_pairs.csv").open())-1+sum(1 for _ in (run/"dem_step_pairs.csv").open())-1)} 配对行。每器件跨帧聚合后做1000次 paired bootstrap，同时统计 ideal、mismatch、总误差及交叉项。Y4 400 个留出条件的最好误差变化中位数仅 {min(float(x["p50_error_change_pct"]) for x in dem if x["candidate"]=="Y4" and x["split"]=="holdout"):.3f}%，无条件同时超过 Y0/最强简单对照阈值。理想无失配时 DEM 无输出和收益。Y2BP 最佳中位改善同量级，普通轮转在若干低幅条件反而恶化明显。Y4 的失配分量、邻带或个别杂散可下降，但系统总误差受其他项主导。没有真实独立 PA 响应依据，暂停全套 DEM RTL；非理想条件/最坏器件/翻转和最短脉冲见 dem_summary.csv。','', '## 八、保护、复现与缺口','', '所有新实现仅 research/v2/round2，运行日志、长轨迹、商业库及网表在本机 ignored runs 中。冻结文件 SHA256 与 tracked Git diff 前后核查一致。Phase 0 内容和两个 release 分支未修改。反馈包收录原始配对行、短轨迹、首差异、代码和 manifest。用 commands.sh/研究目录 run_round2.sh 复跑，不提交、不推送。','', '尚不能宣称：B1/K4 完整四路顶层 DC/PT/hold/DFT/动态功耗签核，C2 集成共享面积/能量收益，STEP 多档生命周期切换、标准射频绝对掩模，实际 PA/通道、板级及硅上测量。独立组级和单支路 PPA 均有明确 scope。','']
 (stage/'REVIEW_CN.md').write_text('\n'.join(lines)+'\n')
 # Files with normalized raw evidence, excluding commercial artifacts and long traces.
 for name in ('cases.csv','alignment.csv','events.csv','outer_alignment.csv','pre_fifo.csv','clip_stats.csv','clip_stats_communication.csv','x1.csv','x2.csv','x2_communication.csv','x2_2x2.csv','ppa.csv','step_pairs.csv','step_summary.csv','dem_summary.csv','summary.csv','step_rtl.csv','step_rtl_selected.csv','all_communication_cases.csv','communication_stress.csv','communication_stress_corrected.csv','upstream_oracle.csv','uvm_repeat.json','holdout_repeat.json','dem_common_control.csv','tool_versions.txt','git_before.txt','protected_before.sha256','protected_after.sha256','protected_symlinks.txt','kit_check.log','local_cases.csv','cases.diff'):
  shutil.copy2(run/name,stage/name)
 with (stage/'dem_pairs.csv').open('wb') as dest:
  for i,p in enumerate((run/'dem_pairs.csv',run/'dem_step_pairs.csv')):
   with p.open('rb') as of:
    if i:of.readline()
    shutil.copyfileobj(of,dest)
 for filename in sorted(run.glob('step_settings_*.csv')):shutil.copy2(filename,stage/filename.name)
 for filename in ('criteria.md','signals.md'):shutil.copy2(SRC/'docs'/filename,stage/filename)
 # Short trace samples and diagnostic failures.
 samples=stage/'samples';samples.mkdir(exist_ok=True);fail=stage/'failures';fail.mkdir(exist_ok=True)
 for name in ('R01','R02','R04'):
  c=run/'reprobe'/name;d=samples/name;d.mkdir(exist_ok=True)
  for pat,fn,limit in [('*.d1.csv','d1.csv',None),('*.d2.csv','d2.csv',None),('*.cycles.csv','d4_cycles.csv',129),('*.d0.csv','d0.csv',129),('*.outer.csv','outer.csv',129),('*.config.csv','config.csv',129),('*.events.csv','events.csv',None)]:
   source=next(c.glob(pat));rows=source.read_text().splitlines();(d/fn).write_text('\n'.join(rows[:limit] if limit else rows)+'\n')
  for source in c.glob('*.d3.csv'):
   branch=re.search(r'g_branch\[(\d)\]',source.name)[1];(d/f'd3_b{branch}.csv').write_text('\n'.join(source.read_text().splitlines()[:257])+'\n')
  pre=next((run/'preprobe'/name).glob('*.d1pre.csv'));(d/'d1_pre.csv').write_text('\n'.join(pre.read_text().splitlines()[:129])+'\n')
  shutil.copy2(c/'alignment_scalar.json',d/'alignment.json')
  log=(c/'sim.log').read_text(errors='replace');(d/'uvm_summary.log').write_text('\n'.join(l for l in log.splitlines() if re.search(r'SKU_PASS|THERMO5_.*PASS|^UVM_(ERROR|FATAL)\s*:',l))+'\n')
 for fault in ('Q','GROUP','STALL','SIGN'):
  p=run/'faults'/f'{fault}.log';(fail/f'{fault}.log').write_text('\n'.join(l for l in p.read_text().splitlines() if 'Fatal:' in l or 'DIFF' in l)+'\n')
 shutil.copy2(run/'prefix/input.mem',fail/'fault_input.mem')
 if (run/'faults/minimal_65.mem').exists():
  shutil.copy2(run/'faults/minimal_65.mem',fail/'minimal_65.mem')
  for fault in ('Q','GROUP','STALL','SIGN'):
   p=run/'faults'/f'{fault}_minimal.log'
   if p.exists():(fail/f'{fault}_minimal.log').write_text('\n'.join(l for l in p.read_text().splitlines() if 'Fatal:' in l or 'DIFF' in l)+'\n')
 mini=run/'faults/minimized'
 if (mini/'results.csv').exists():
  md=fail/'minimized';md.mkdir(exist_ok=True);shutil.copy2(mini/'results.csv',md/'results.csv')
  for item in records(mini/'results.csv'):
   if item['caught']=='True':
    n=item['input_words'];fault=item['fault'];shutil.copy2(mini/f'input_{n}.mem',md/f'{fault}_input_{n}.mem');log=mini/f'{fault}_{n}.log';(md/f'{fault}.log').write_text('\n'.join(x for x in log.read_text().splitlines() if 'Fatal:' in x or 'DIFF' in x)+'\n')
 for src,name in [(run/'R01/alignment_faults.json','initial_D2_sampling_difference.json'),(run/'reprobe/R04/alignment_faults_pre_reset_fix.json','initial_reset_epoch_difference.json')]:
  if src.exists():shutil.copy2(src,fail/name)
 for name,p in [('prefix_random',run/'prefix/run.log'),('prefix_ofdm',run/'prefix/ofdm.log'),('C2',run/'shared/run.log'),('group_compare',run/'group_compare/run.log'),('pilot',run/'pilot.log')]:
  (samples/f'{name}.log').write_text('\n'.join(l for l in p.read_text(errors='replace').splitlines() if 'PASS' in l or 'Worst absolute' in l)+'\n')
 # Reproducible per-case argv and compiler flags.
 cmd_dir=stage/'case_commands';cmd_dir.mkdir(exist_ok=True)
 for c in sorted((run/'reprobe').glob('R??')):shutil.copy2(c/'result.json',cmd_dir/f'{c.name}.json')
 for c in sorted((run/'reprobe').glob('build_probe*')):
  if (c/'build_command.json').exists():shutil.copy2(c/'build_command.json',cmd_dir/f'{c.name}_build.json')
 for c in sorted((run/'trace_replay').glob('R??')):
  if (c/'trace_stats.csv').exists():shutil.copy2(c/'trace_stats.csv',cmd_dir/f'{c.name}_pilot_trace_stats.csv')
 # Synthesized metrics and report snippets, omit vendor libraries/netlists and full commercial logs.
 synth=stage/'synthesis_evidence';synth.mkdir(exist_ok=True)
 for p in [*sorted((run/'synthesis').glob('*')),*sorted((run/'group_synthesis').glob('*'))]:
  if not p.is_dir():continue
  d=synth/p.name;d.mkdir(exist_ok=True)
  for n in ('area.rpt','qor.rpt','timing.rpt','vectorless_power.rpt','exit.txt'):
   f0=p/n
   if f0.exists():
    t=f0.read_text(errors='replace');pick=[l for l in t.splitlines() if re.search(r'Total cell area:|Number of sequential cells:|Noncombinational area:|slack \(|Worst Hold Violation:|No\. of Hold Violations:|Max Trans Violations:|Max Cap Violations:|Dynamic Power|Leakage Power|Internal Power|Switching Power|^Version:|^Design :|^Report :|^Date',l)];(d/n).write_text('\n'.join(pick if n!='exit.txt' else [t.strip()])+'\n')
 # Research source; no pycache, no original project code or vendor data.
 code=stage/'research_code';shutil.copytree(SRC,code,dirs_exist_ok=True,ignore=shutil.ignore_patterns('__pycache__','*.pyc','REVIEW_CN.md'))
 commands=stage/'commands.sh';commands.write_text(f'''#!/usr/bin/env bash\n# Local reproduction; use a new RUN for a fresh experiment.\nset -euo pipefail\nROOT={ROOT}\nRUN={run}\ncd "$ROOT"\n# All/resume (cached valid evidence checked)\nresearch/v2/round2/scripts/run_round2.sh resume "$RUN"\n# Single-case rerun to independent folder in current run\n# python3 research/v2/round2/scripts/baseline.py "$RUN/reprobe" --stage replay --case R01 --suffix _manual_repeat\n# python3 research/v2/round2/models/align.py "$RUN/reprobe/R01_manual_repeat"\n# Raw path indexes are relative to RUN in manifest.json.\n''');commands.chmod(0o755)
 # All raw evidence is local, indexed by digest. Include long traces as digest rows, not contents.
 raw_index={}
 for p in [*run.glob('reprobe/R??/*.csv'),*run.glob('reprobe/R??/result.json'),*run.glob('preprobe/R??/*.d1pre.csv'),*run.glob('synthesis/*/*.rpt'),*run.glob('group_synthesis/*/*.rpt'),*run.glob('synthesis/*/dc.log'),*run.glob('group_synthesis/*/dc.log'),*run.glob('step_rtl/*/sim.log'),*run.glob('trace_replay/*/*.csv'),*run.glob('faults/*.log'),*run.glob('build_unprobed/build.log'),*run.glob('reprobe/build_probe*/build.log')]:
  if p.is_file():raw_index[str(p.relative_to(run))]=sha(p)
 manifest=dict(branch=git('branch','--show-current'),head=git('rev-parse','HEAD'),product_ref='7c787bbc70a1c8c871ea2a2d23d9b6d6c59c5679',run=str(run),kit_sha256=sha(Path('/home/ray/Downloads/DSM_V2.0_Round2.zip')),screening_sha256='d2398d70cc0a41d0edc35c855041a67eb6c8920291be0c5537922859f8a294a0',phase0_manifest_sha256=sha(ROOT/'research/baseline/baseline_manifest.json'),original_status=(run/'git_before.txt').read_text(),final_status=git('status','--short','--branch'),product_diff=git('diff','--name-only','HEAD','--','rtl','verification','configs','filelists','fpga','models','asic','release'),protected_hash_files_match=sha(run/'protected_before.sha256')==sha(run/'protected_after.sha256'),tools={'VCS':'V-2023.12-SP1_Full64','DC':'V-2023.12-SP1','Python':sys.version.split()[0],'numpy':np.__version__},source_hashes={str(p.relative_to(ROOT)):sha(p) for p in SRC.rglob('*') if p.is_file() and '__pycache__' not in p.parts and p.name!='REVIEW_CN.md'},raw_index=raw_index,comm_index='all_communication_cases.csv contains all D0/D1/D4/reference SHA256; paths RUN/comm/<case>/',counts=ac,artifact_sha256={str(p.relative_to(stage)):sha(p) for p in stage.rglob('*') if p.is_file() and p.name!='manifest.json'})
 assert manifest['protected_hash_files_match'] and not manifest['product_diff'];(stage/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
 shutil.copy2(stage/'REVIEW_CN.md',SRC/'docs/REVIEW_CN.md')
 required=['REVIEW_CN.md','decision.csv','manifest.json','signals.md','commands.sh','cases.csv','alignment.csv','events.csv','clip_stats.csv','x1.csv','x2.csv','ppa.csv','step_pairs.csv','dem_pairs.csv','summary.csv'];assert all((stage/n).is_file() for n in required)
 zp=hand/'DSM_V20_Round2_Feedback.zip'
 with zipfile.ZipFile(zp,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
  for p in sorted(stage.rglob('*')):
   if p.is_file():z.write(p,p.relative_to(stage))
 with zipfile.ZipFile(zp) as z:assert z.testzip() is None;assert set(required)<=set(z.namelist())
 (hand/'DSM_V20_Round2_Feedback.zip.sha256').write_text(sha(zp)+'  '+zp.name+'\n')
 print(str(zp),sha(zp),zp.stat().st_size,flush=True)
if __name__=='__main__':assemble(Path(sys.argv[1]).resolve())
