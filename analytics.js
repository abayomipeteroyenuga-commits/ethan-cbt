const esc = value => String(value ?? '').replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
const pct = value => Number(value || 0).toFixed(1) + '%';
const stat = (label,value,detail) => '<div class="stat"><div class="stat-label">'+esc(label)+'</div><div class="stat-value">'+esc(value)+'</div><div class="stat-foot">'+esc(detail)+'</div></div>';
function downloadCSV(name,headers,rows){
  const cell=v=>'"'+String(v??'').replaceAll('"','""')+'"';
  const csv=[headers,...rows].map(row=>row.map(cell).join(',')).join('\r\n');
  const blob=new Blob([csv],{type:'text/csv;charset=utf-8'});
  const url=URL.createObjectURL(blob);const a=document.createElement('a');a.href=url;a.download=name;a.click();URL.revokeObjectURL(url);
}
export async function renderAnalyticsPage({sb,institutionId,container,fetchSubjects}){
  const [resultsRes,examsRes,subjects]=await Promise.all([
    sb.from('exam_results').select('id,exam_id,candidate_user_id,total_score,max_score,percentage,decision,is_published,graded_at,created_at,institution_id').eq('institution_id',institutionId).order('created_at',{ascending:false}).limit(2000),
    sb.from('exams').select('id,title,subject_id,pass_mark_percent').eq('institution_id',institutionId),
    fetchSubjects()
  ]);
  if(resultsRes.error)throw resultsRes.error;
  if(examsRes.error)throw examsRes.error;
  const allResults=resultsRes.data||[], exams=examsRes.data||[];
  const examMap=new Map(exams.map(e=>[e.id,e]));
  const subjectMap=new Map(subjects.map(s=>[s.id,s.name]));
  const candidateIds=[...new Set(allResults.map(r=>r.candidate_user_id).filter(Boolean))];
  const profileRes=candidateIds.length?await sb.from('profiles').select('user_id,full_name,email').in('user_id',candidateIds):{data:[],error:null};
  if(profileRes.error)throw profileRes.error;
  const profileMap=new Map((profileRes.data||[]).map(p=>[p.user_id,p.full_name||p.email||'Candidate']));
  const scoreOf=r=>r.percentage!==null&&r.percentage!==undefined&&Number.isFinite(Number(r.percentage))?Number(r.percentage):(Number(r.max_score)>0?Number(r.total_score||0)/Number(r.max_score)*100:0);
  const filterPeriod=(rows,range)=>{
    if(range==='all')return rows;
    const days=range==='30'?30:range==='90'?90:365, cutoff=Date.now()-days*86400000;
    return rows.filter(r=>new Date(r.graded_at||r.created_at||0).getTime()>=cutoff);
  };
  const statsFor=rows=>{
    const values=rows.map(scoreOf).filter(Number.isFinite), sorted=[...values].sort((a,b)=>a-b);
    const mean=values.length?values.reduce((a,b)=>a+b,0)/values.length:0;
    const median=sorted.length?(sorted.length%2?sorted[(sorted.length-1)/2]:(sorted[sorted.length/2-1]+sorted[sorted.length/2])/2):0;
    const deviation=values.length?Math.sqrt(values.reduce((sum,v)=>sum+(v-mean)**2,0)/values.length):0;
    const passed=rows.filter(r=>{const decision=String(r.decision||'').toLowerCase();if(['pass','passed'].includes(decision))return true;if(['fail','failed'].includes(decision))return false;const configured=Number(examMap.get(r.exam_id)?.pass_mark_percent);return scoreOf(r)>=(Number.isFinite(configured)?configured:50);}).length;
    return {count:rows.length,mean,median,deviation,passed,passRate:rows.length?passed/rows.length*100:0,high:values.length?Math.max(...values):0,low:values.length?Math.min(...values):0};
  };
  const render=range=>{
    const rows=filterPeriod(allResults,range), stats=statsFor(rows);
    const bands=[['0–39%',0,40],['40–49%',40,50],['50–59%',50,60],['60–69%',60,70],['70–79%',70,80],['80–100%',80,101]];
    const bandCounts=bands.map(b=>({label:b[0],count:rows.filter(r=>scoreOf(r)>=b[1]&&scoreOf(r)<b[2]).length}));
    const maxBand=Math.max(1,...bandCounts.map(b=>b.count));
    const examGroups=new Map(),subjectGroups=new Map(),candidateGroups=new Map();
    rows.forEach(r=>{
      if(!examGroups.has(r.exam_id))examGroups.set(r.exam_id,[]);examGroups.get(r.exam_id).push(r);
      if(!candidateGroups.has(r.candidate_user_id))candidateGroups.set(r.candidate_user_id,[]);candidateGroups.get(r.candidate_user_id).push(r);
      const exam=examMap.get(r.exam_id)||{},subject=subjectMap.get(exam.subject_id)||'General';
      if(!subjectGroups.has(subject))subjectGroups.set(subject,[]);subjectGroups.get(subject).push(r);
    });
    const examRows=[...examGroups.entries()].map(([id,list])=>{const e=examMap.get(id)||{};return {title:e.title||'Examination',subject:subjectMap.get(e.subject_id)||'General',...statsFor(list)};}).sort((a,b)=>b.count-a.count);
    const subjectRows=[...subjectGroups.entries()].map(([name,list])=>({name,...statsFor(list)})).sort((a,b)=>b.mean-a.mean);
    const candidateRows=[...candidateGroups.entries()].map(([id,list])=>({name:profileMap.get(id)||'Candidate',...statsFor(list)})).sort((a,b)=>b.mean-a.mean);
    const examHtml=examRows.map(e=>'<tr><td><strong>'+esc(e.title)+'</strong><div class="small muted">'+esc(e.subject)+'</div></td><td>'+e.count+'</td><td>'+pct(e.mean)+'</td><td>'+pct(e.passRate)+'</td><td>'+e.median.toFixed(1)+'%</td><td>'+e.deviation.toFixed(1)+'</td></tr>').join('');
    const subjectHtml=subjectRows.map(s=>'<tr><td><strong>'+esc(s.name)+'</strong></td><td>'+s.count+'</td><td>'+pct(s.mean)+'</td><td>'+pct(s.passRate)+'</td><td>'+pct(s.high)+'</td></tr>').join('');
    const candidateHtml=candidateRows.slice(0,10).map(s=>'<tr><td><strong>'+esc(s.name)+'</strong></td><td>'+s.count+'</td><td>'+pct(s.mean)+'</td><td>'+pct(s.passRate)+'</td></tr>').join('');
    container.innerHTML=
      '<div class="page-head"><div><div class="eyebrow">ASSESSMENT INTELLIGENCE</div><h1>Performance analytics</h1><p>Understand examination outcomes, score distribution and subject-level performance.</p></div><div class="head-actions"><button class="btn" id="print-analytics">Print report</button><button class="btn btn-primary" id="export-analytics">Export CSV</button></div></div>'+
      '<div class="analytics-toolbar"><div><label for="analytics-period">Reporting period</label><select id="analytics-period"><option value="all" '+(range==='all'?'selected':'')+'>All available results</option><option value="30" '+(range==='30'?'selected':'')+'>Last 30 days</option><option value="90" '+(range==='90'?'selected':'')+'>Last 90 days</option><option value="365" '+(range==='365'?'selected':'')+'>Last 12 months</option></select></div><span>'+rows.length+' graded result record(s) · '+(allResults.length>=2000?'Showing latest 2,000 records':'Live institution records')+'</span></div>'+
      '<div class="stats analytics-stats">'+stat('Graded attempts',stats.count,'Submitted and graded results')+stat('Average score',pct(stats.mean),'Mean percentage')+stat('Pass rate',pct(stats.passRate),stats.passed+' passing attempt(s)')+stat('Median score',pct(stats.median),'Middle score')+stat('Highest score',pct(stats.high),'Best recorded attempt')+stat('Score deviation',stats.deviation.toFixed(1),'Standard deviation · percentage points')+'</div>'+
      '<div class="grid-two analytics-grid"><section class="panel"><div class="panel-head"><div><h3>Score distribution</h3><p>Number of graded attempts in each score band</p></div></div><div class="panel-body"><div class="analytics-bars">'+bandCounts.map(b=>'<div class="analytics-bar-row"><span>'+b.label+'</span><div class="analytics-bar-track"><i style="width:'+(b.count/maxBand*100)+'%"></i></div><b>'+b.count+'</b></div>').join('')+'</div></div></section>'+
      '<section class="panel"><div class="panel-head"><div><h3>Assessment snapshot</h3><p>Institution-wide performance indicators</p></div></div><div class="panel-body"><div class="analytics-metrics"><div><span>Unique candidates</span><b>'+candidateGroups.size+'</b></div><div><span>Examinations attempted</span><b>'+examGroups.size+'</b></div><div><span>Lowest score</span><b>'+pct(stats.low)+'</b></div><div><span>Highest score</span><b>'+pct(stats.high)+'</b></div></div><p class="small muted" style="margin:14px 0 0">Pass/fail is calculated against each examination pass mark. Unreleased results are included in staff analytics but remain hidden from candidates.</p></div></section></div>'+
      '<section class="panel analytics-section"><div class="panel-head"><div><h3>Examination performance</h3><p>Compare average scores and pass rates across examinations</p></div></div><div class="table-wrap"><table><thead><tr><th>Examination</th><th>Attempts</th><th>Average</th><th>Pass rate</th><th>Median</th><th>Deviation</th></tr></thead><tbody>'+(examHtml||'<tr><td colspan="6">No graded results in this reporting period.</td></tr>')+'</tbody></table></div></section>'+
      '<div class="grid-two analytics-section"><section class="panel"><div class="panel-head"><div><h3>Subject performance</h3><p>Subject results aggregated across examinations</p></div></div><div class="table-wrap"><table><thead><tr><th>Subject</th><th>Attempts</th><th>Average</th><th>Pass rate</th><th>Top score</th></tr></thead><tbody>'+(subjectHtml||'<tr><td colspan="5">No subject results available.</td></tr>')+'</tbody></table></div></section>'+
      '<section class="panel"><div class="panel-head"><div><h3>Top candidate averages</h3><p>Top ten by average percentage in this period</p></div></div><div class="table-wrap"><table><thead><tr><th>Candidate</th><th>Attempts</th><th>Average</th><th>Pass rate</th></tr></thead><tbody>'+(candidateHtml||'<tr><td colspan="4">No candidate results available.</td></tr>')+'</tbody></table></div></section></div>'+
      '<div class="notice-strip analytics-note">This report uses graded examination result records. Question-level difficulty, distractor analysis and discrimination indices are not inferred from overall scores.</div>';
    container.querySelector('#analytics-period').addEventListener('change',e=>render(e.target.value));
    container.querySelector('#print-analytics').addEventListener('click',()=>window.print());
    container.querySelector('#export-analytics').addEventListener('click',()=>{
      const exportRows=rows.map(r=>{const e=examMap.get(r.exam_id)||{};return [profileMap.get(r.candidate_user_id)||'Candidate',e.title||'Examination',r.total_score,r.max_score,scoreOf(r),r.decision,r.is_published?'Published':'Withheld',r.graded_at||r.created_at];});
      downloadCSV('ethan-cbt-performance-analytics.csv',['Candidate','Examination','Score','Maximum score','Percentage','Decision','Result release','Graded at'],exportRows);
    });
  };
  render('all');
}
