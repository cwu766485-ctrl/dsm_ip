"""Current phase evidence for the Chinese integration report."""
import csv
import json
import re
from pathlib import Path


def read_json(path):
    return json.loads(path.read_text()) if path.is_file() else {}


def evidence_lines(out):
    lines=['','## Phase 0–8 实际执行记录','']
    pre=read_json(out/'phase0/preflight.json')
    lines.extend([
        '### Phase 0 — 基线、资产与工具', '',
        f"- 本轮独立 worktree 从 {pre.get('baseline','NA')} 展开。研究保护清单匹配 {pre.get('protected_research_matches','NA')}/675，研究树原始脏文件 {pre.get('research_files_copied','NA')} 项，Release 原始脏文件 {pre.get('release_dirty_files_preserved','NA')} 项。",
        f"- 历史 Entry 摘要 `{pre.get('historical_entry_sha256','NA')}`，历史两包共核验 {pre.get('historical_artifacts_checked','NA')} 项。证据为 `phase0/preflight.json`、`protection_before.json` 和本轮输入索引。",
        '- VCS V-2023.12-SP1、VC Formal V-2023.12-SP2、DC V-2023.12-SP1、PT V-2023.12-SP2、ICC2 V-2023.12-SP3 与本地 RVT 库经真实运行核实。Formality 以各范围实际 LEC 报告为准。XSim Windows 程序执行返回 126。', '',
        '### Phase 1 — 冻结原生 A0', '',
        '- 原始 EF1 核字节冻结，未修改其算术或流水。新树内隔离基准 16/16，所有候选与冻结 A0 的公共轨迹逐文件一致。数据来源为 `uvm_cases.csv` 与 `alignment.csv`。', '',
        '### Phase 2 — RTL 选择与强对照', '',
        '- EF1_IMPL=0/1/2/3 分别为 A0/G8/K4/P2。编译期参数向 ASIC 顶层、四支路及现有 frontend 传播。非零选项限定 EF1 W=16、CHANNELS=32、STEP=7168，P2 启用研究宏。缺省值 0。',
        '- G8 两级组内/组间前缀，K4 八级四点局部链，P2 固定 3+2 平衡 stride 切点。候选共享残差状态、补偿延迟、输出顺序、advance 和 bridge。17 位截断、32 次推进延迟、II=1 与 DPD/TI-DUC 配置固定。绑定结果见 `binding.json`。', '',
        '### Phase 3 — 独立金模、真实 miter 与 Formal', '',
        '- Python 以逐 lane 串行取模累加复核新采集 D1/D4，并执行历史数据回放。数学模型与历史记录分别登记。真实 miter 有 8 个种子，后续增加源端 valid 保持、15 种 ready 掩码及每种子 262,144 个饱和组合。8 项故障注入均由真实 DUT 首差异捕获。',
        '- 真实 SEC 控制性质分别证明 3/4，外部 payload 仍未收敛。实际局部算术断言 G8 194/194、K4 578/578、P2 386/386。实际流水断言 G8 383/383、P2 639/639，K4 541/1139。新增真实反馈检查 A0 113/113、其余三版各 134/134。A0 分组流水辅助检查仅 1/515 收敛，工具记录主机过载；完整证明缺口仍存在。深度、覆盖见 `formal_depths/`、`formal_witness/`、`formal_feedback/` 和 `formal_a0_pipeline/`。', '',
        '### Phase 4 — 业务流、UVM、Lint/CDC', '',
        '- 4×16 原生 UVM、每版 16 条原始 TI-DUC 长帧与额外 high-PAPR、2 组 RF directed/QAM。每版 4,685,824 个正式长帧有效位由独立参考匹配。有效字、填充、复位丢弃、在途按接受事件核账。',
        '- 8 组 raw URG 覆盖，未引入排除规则。实际 SpyGlass RDC 原四版各 10,364 条同一既有规则消息，新增与缺失均为 0。G8/K4 的组合有序赋值 W415a 已审阅；RDC 父级契约仍需单独签核。', '',
        '### Phase 5 — DC、PT、Formality、GLS', '',
        '- 统一 28 nm RVT、慢/快库、ICG、时钟、I/O、优化 guardband 和 derate。面积由本轮 post-repair 原始 DC 报告读取。PT 保留原项目 SDC 分析、优化 guardband 复核与 CDC bounds 独立上下文。两个分析配置具有各自的 CSV 与原始报告。',
        '- `untested_categories.csv` 逐检查类别、引脚、工具原因归并原始记录。未测计数包含功能模式下常量/无时钟等库检查，须核对具体引脚及被激活边沿，尚无完整覆盖签核时维持 OPEN。',
    ])
    for scope in ('four','top'):
        for variant in ('A0','G8','K4','P2'):
            fm=out/'fm'/scope/variant/'fm.log';gls=out/'gls'/scope/variant/'products.json'
            fm_state='PASS' if fm.is_file() and re.search(r'^V21_FM_PASS$',fm.read_text(errors='replace'),re.M) else '未完成/未通过'
            gls_state='PASS' if gls.is_file() else '未完成/未通过'
            lines.append(f'- {scope} / {variant}：本版 RTL 对网表 LEC {fm_state}，GLS {gls_state}。')
    extended=list((out/'formal_extended').glob('*/properties.txt'))
    if extended:
        lines.extend(['','### 扩展形式证明重试',''])
        for report in sorted(extended):
            text=report.read_text(errors='replace')
            match=re.search(r'> Assertion\s*\n\s*- # found\s*:\s*(\d+)(.*?)(?=\n\s*>|\n\s*List Results)',text,re.S)
            proven=re.search(r'# proven\s*:\s*(\d+)',match[2]) if match else None
            if match:lines.append(f'- {report.parent.name}：延长工具时限后的真实 RTL 证明通过 {proven[1] if proven else 0}/{match[1]} 项, 逐性质收敛情况见 `{report.relative_to(out)}`。')
    auto=list((out/'formal_auto').glob('*/properties.txt'))
    if auto:
        lines.extend(['','### 独立自动抽象形式证明尝试',''])
        for report in sorted(auto):
            text=report.read_text(errors='replace')
            match=re.search(r'> Assertion\s*\n\s*- # found\s*:\s*(\d+)(.*?)(?=\n\s*>|\n\s*List Results)',text,re.S)
            proven=re.search(r'# proven\s*:\s*(\d+)',match[2]) if match else None
            if match:lines.append(f'- {report.parent.name}：原生 RTL、原性质和假设保持一致，工具自动抽象配置证明 {proven[1] if proven else 0}/{match[1]} 项，证据 `{report.relative_to(out)}`。')
    trace_disposition=out/'formal_auto_trace/trace_disposition.json'
    if trace_disposition.is_file():
        trace=json.loads(trace_disposition.read_text())
        lines.append(f"- G8 自动抽象轨迹的原始 payload falsified/64 字 cover 均在深度 4。未抽象的原生 RTL FSDB 内部赋值复放不可满足；实际 VCS 仅复放两个轨迹的顶层输入，分别 {trace['vcs_payload_samples']} / {trace['vcs_cover_samples']} 个采样拍，差异 {trace['vcs_payload_mismatches']} / {trace['vcs_cover_mismatches']}，接受数均为 3。未发现真实 RTL 反例，完整 SEC 仍 INCONCLUSIVE；证据保留在 formal_auto_trace。")
    a0_trace_disposition=out/'formal_auto_trace/a0_trace_disposition.json'
    if a0_trace_disposition.is_file():
        trace=json.loads(a0_trace_disposition.read_text())
        lines.append(f"- A0 自动抽象的 {trace['abstract_falsified']} 项局部性质结果保存为 {trace['concrete_replayed_traces']} 条工具轨迹，未抽象原生 RTL 对全部 {trace['concrete_replayed_properties']} 项执行实际 replay，falsified {trace['concrete_replay_falsified']}，inconclusive {trace['concrete_replay_inconclusive']}。另一个具体深度 5 运行 {trace['concrete_depth5_inconclusive']} 项仍未收敛，未重现功能反例。先前真实无界已证明 77/515 保持独立记录。")
    lines.extend(['','### Phase 6 — 独立活动功耗','', '- five scenes 使用各自映射网表模拟输出、FSDB 时间窗、SAIF 活动与对应库。满载能量按 64 个并行位置及实际完成字数归一化。静默完成字数为 0，能量 NA。共享业务输入摘要和计数见各 `window.json`。'])
    for scope in ('four','top'):
        for variant in ('A0','G8','K4','P2'):
            root=out/'power'/scope/variant;windows=list(root.glob('*/window.json'))
            lines.append(f'- {scope} / {variant}：活动窗 {len(windows)}/5，完整功耗产物清单 {"已生成" if (root/"products.json").is_file() else "待完成"}。')
    breakdown=out/'power_breakdown.csv'
    if breakdown.is_file():
        for row in csv.DictReader(breakdown.open()):
            if row['scope']=='top' and row['scene']=='active_256qam' and row.get('ramp_resolved_pins'):
                watts=float(row['ramp_affected_cell_total_W']) if row.get('ramp_affected_cell_total_W') else None
                affected=f'{watts*1000:.6f} mW' if watts is not None else 'NA'
                lines.append(f"- {row['variant']} 顶层满载表外斜率共 {row['ramp_resolved_pins']} 个解析引脚，非零翻转 {row['ramp_nonzero_toggle_pins']} 个，类型 {row['ramp_pin_classes']}，相关单元总功耗 {affected}。证据为 `{row['ramp_evidence']}`。相关单元合计包含其他引脚的真实活动，不能作为斜率外推误差上限。")
    lines.extend(['','### Phase 7 — 物理实现','', '- 本地 ICC2 能加载匹配 RVT NDM、9M 工艺技术文件和 typical TLU+。首次 G8 单支路 smoke 真实完成 placement、CTS、详细布线及寄生提取；信号布线无开路/DRC，PG 检查发现 3154 条 M1 DRC（475 间距、2679 最小边）。局部完整信号寄生注释后的 25°C PT 最差 hold -0.16 ns，未达到物理门槛。原始 `physical_smoke/G8_single_attempt1/` 保留。', '- 五角试验 `G8_single_attempt4_mcmm` 真实完成布线与支路寄生提取，信号开路和 DRC 均为零。全 PG 检查 3430 条 M1 违例，五角 PT 最差输入 hold 约 -0.24 ns；相同延迟的 ICC2 边界验证复现约 -0.23 ns。门级 LEC 初次失败，采用工具文档定义的锁存式 ICG 识别算法后实际通过 5339 个比较点。两次结果及全部诊断均保留。最新 `G8_single_attempt6_boundary` 实际完成统一边界预算、filler、布线、五角寄生/PT 和 5339 点门级 LEC。信号 DRC/开路与 PG 浮空均为零，全 PG DRC 3729 条，最差输入 hold 仍约 -0.24 ns。PG 对比诊断显示忽略标准单元时无违例，完整检查的 M1 引脚/轨道交互仍未关闭，诊断条件不作为门槛。typical RC 为诊断选择，完整 signoff RC 关系仍待工艺输入审核。'])
    stopped=read_json(out/"user_stop_boundary.json")
    if stopped:
        lines.append("- 用户于 2026-12-22 17:38 CST 要求因磁盘空间完成当前 A0 F 后端实验后停止。剩余顶层模式 " + ", ".join(stopped["remaining_top_modes"]) + " 标为 USER_STOP / NA；后续队列已取消。PG 与 signoff RC 资源缺项及所有实际未闭合结果仍保留。")
        if stopped.get("remaining_activity_scenes"):
            lines.append("- 用户于 19:10 CST 将停止节点提前至 A0 F 的 active_256qam 实测功耗报告。该场景实际 SDF GLS/SAIF/PT 完成，工具退出码 0。后续 " + ", ".join(stopped["remaining_activity_scenes"]) + " 未启动；外层功耗驱动退出 -15 属于用户止点，见 pt_user_stop.json。")
    for folder in sorted((out/'physical').glob('*/*/[FU]')):
        if (folder/'same_run_alias.json').is_file():
            lines.append(f"- {'/'.join(folder.relative_to(out).parts[1:])}：A0 F/U 网表、轮廓、I/O 放置规则、PVT 和优化条件完全一致，引用已核验 F 的实际物理运行。")
            continue
        log=folder/'icc2.log'
        markers=re.findall(r'^V21_APR_(\w+)_COMPLETE$',log.read_text(errors='replace'),re.M) if log.is_file() else []
        continuation=folder/'icc2_resume.log'
        if continuation.is_file():
            for marker in re.findall(r'^V21_APR_(\w+)_COMPLETE$',continuation.read_text(errors='replace'),re.M):
                if marker not in markers:markers.append(marker)
        checkpoints=list(dict.fromkeys(re.findall(r'^V21_APR_CHECKPOINT_(\w+)$',(log.read_text(errors='replace') if log.is_file() else '')+(continuation.read_text(errors='replace') if continuation.is_file() else ''),re.M)))
        checks=[f"内部保存点 {', '.join(checkpoints)}"] if checkpoints else []
        for stage, prefix in (('floorplan',''),('placement','place_'),('cts','cts_'),('route','route_')):
            report=folder/(prefix+'pg_drc.rpt')
            if report.is_file():
                body=report.read_text();count=re.search(r'Total number of errors found:\s*(\d+)',body)
                if count or 'No errors found.' in body:checks.append(f'{stage} PG DRC {count[1] if count else 0}')
        stage_details='；'+ '，'.join(checks) if checks else ''
        lines.append(f"- {'/'.join(folder.relative_to(out).parts[1:])}：{', '.join(markers) if markers else '未完成阶段标志'}{stage_details}。")
    for folder in sorted(list((out/'failed_attempts').glob('physical_*/*/[FU]'))+list((out/'failed_attempts').glob('host_restart*/*/[FU]'))):
        log=folder/'icc2.log'
        if log.is_file():
            markers=re.findall(r'^V21_APR_(\w+)_COMPLETE$',log.read_text(errors='replace'),re.M)
            lines.append(f"- 保留的中断尝试 `{folder.relative_to(out)}`：{', '.join(markers) if markers else '未完成阶段标志'}，详见原始日志与失败记录。")
    lines.extend(['','### Phase 8 — 交付与回退','', '- 隔离复建第一次受父目录 Git 仓库发现影响，第二次暴露 CRLF 上下文差异。限定 Git 发现范围、按 CRLF 属性还原后，产品文件及 filelist 验证通过。隔离目录运行缺省 A0 R01、显式 G8 R01/R15、长帧/RF、显式 A0 R01，均通过。证据见 `rollback/results.json`。', '- 原研究及 Release 的 dirty 文件与状态复检、实际修改清单、CSV 原始报告索引、包内逐文件 SHA-256 随本次报告生成。所有历史、模型、实际测量和未收敛状态分列登记。'])
    return lines
