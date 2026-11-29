const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const edgePath = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';

function markdownToHtml(md, title) {
  // Convert markdown to clean HTML
  let html = md
    // Code blocks
    .replace(/```(\w+)?\n([\s\S]*?)```/g, (match, lang, code) => {
      if (lang === 'mermaid') {
        return `<pre class="mermaid">${code.trim()}</pre>`;
      }
      return `<pre><code class="language-${lang || ''}">${escapeHtml(code.trim())}</code></pre>`;
    })
    // Headings
    .replace(/^#### (.*$)/gim, '<h4>$1</h4>')
    .replace(/^### (.*$)/gim, '<h3>$1</h3>')
    .replace(/^## (.*$)/gim, '<h2>$1</h2>')
    .replace(/^# (.*$)/gim, '<h1>$1</h1>')
    // Horizontal rules
    .replace(/^---$/gim, '<hr/>')
    // Bold & italic
    .replace(/\*\*\*(.*?)\*\*\*/g, '<strong><em>$1</em></strong>')
    .replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>')
    .replace(/\*(.*?)\*/g, '<em>$1</em>')
    // Inline code
    .replace(/`([^`]+)`/g, '<code>$1</code>')
    // Links
    .replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2">$1</a>');

  // Convert tables
  html = html.replace(/((?:\|[^\n]+\|\r?\n)+)/g, (match) => {
    const lines = match.trim().split(/\r?\n/);
    if (lines.length < 2) return match;
    const headerLine = lines[0];
    const headerCols = headerLine.split('|').filter(c => c.trim().length > 0);
    let tableHtml = '<table><thead><tr>' + headerCols.map(c => `<th>${c.trim()}</th>`).join('') + '</tr></thead><tbody>';

    for (let i = 2; i < lines.length; i++) {
      const rowCols = lines[i].split('|').filter((c, idx, arr) => idx > 0 && idx < arr.length - 1);
      tableHtml += '<tr>' + rowCols.map(c => `<td>${c.trim()}</td>`).join('') + '</tr>';
    }
    tableHtml += '</tbody></table>';
    return tableHtml;
  });

  // Paragraphs
  const paragraphs = html.split(/\n\n+/).map(p => {
    p = p.trim();
    if (p.startsWith('<h') || p.startsWith('<pre') || p.startsWith('<table') || p.startsWith('<hr') || p.startsWith('<ul>') || p.startsWith('<ol>')) {
      return p;
    }
    // Lists
    if (p.startsWith('- ') || p.startsWith('* ')) {
      const items = p.split(/\n/).map(l => l.replace(/^[-*]\s+/, '').trim()).filter(Boolean);
      return '<ul>' + items.map(it => `<li>${it}</li>`).join('') + '</ul>';
    }
    if (/^\d+\.\s+/.test(p)) {
      const items = p.split(/\n/).map(l => l.replace(/^\d+\.\s+/, '').trim()).filter(Boolean);
      return '<ol>' + items.map(it => `<li>${it}</li>`).join('') + '</ol>';
    }
    return `<p>${p.replace(/\n/g, '<br/>')}</p>`;
  }).join('\n');

  return `<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<title>${escapeHtml(title)}</title>
<script type="module">
  import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.esm.min.mjs';
  mermaid.initialize({ startOnLoad: true, theme: 'neutral' });
</script>
<style>
  @page {
    size: letter;
    margin: 1.8cm 1.5cm;
    @bottom-center {
      content: counter(page);
    }
  }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
    line-height: 1.5;
    color: #24292f;
    font-size: 10.5pt;
    padding: 0;
    margin: 0;
  }
  h1 { font-size: 19pt; color: #0969da; border-bottom: 2px solid #d0d7de; padding-bottom: 8px; margin-top: 0; }
  h2 { font-size: 14pt; color: #1f2328; border-bottom: 1px solid #d0d7de; padding-bottom: 4px; margin-top: 24px; page-break-after: avoid; }
  h3 { font-size: 12pt; color: #24292f; margin-top: 18px; page-break-after: avoid; }
  p, li { text-align: justify; }
  table {
    width: 100%;
    border-collapse: collapse;
    margin: 14px 0;
    font-size: 9pt;
    page-break-inside: avoid;
  }
  th, td {
    border: 1px solid #d0d7de;
    padding: 6px 10px;
    text-align: left;
  }
  th {
    background-color: #f6f8fa;
    font-weight: 600;
  }
  tr:nth-child(even) {
    background-color: #fafbfc;
  }
  code {
    background: #eff1f3;
    padding: 2px 4px;
    border-radius: 4px;
    font-family: Consolas, monospace;
    font-size: 9pt;
  }
  pre {
    background: #f6f8fa;
    border: 1px solid #d0d7de;
    padding: 10px;
    border-radius: 6px;
    font-size: 8.5pt;
    overflow-x: auto;
    page-break-inside: avoid;
  }
  pre.mermaid {
    background: transparent;
    border: none;
    text-align: center;
  }
  hr {
    border: none;
    border-top: 1px solid #d0d7de;
    margin: 20px 0;
  }
  .header-box {
    background: #f0f6fc;
    border-left: 4px solid #0969da;
    padding: 10px 14px;
    margin-bottom: 20px;
    font-size: 9.5pt;
  }
</style>
</head>
<body>
${paragraphs}
</body>
</html>`;
}

function escapeHtml(str) {
  return str.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

const tasks = [
  {
    md: path.join(__dirname, 'Tarea_5.1', 'estudio_analitico.md'),
    html: path.join(__dirname, 'Tarea_5.1', 'estudio_analitico.html'),
    pdf: path.join(__dirname, 'Tarea_5.1', 'estudio_analitico.pdf'),
    title: 'Tarea 5.1: Estudio Analítico de Arquitecturas de Virtualización'
  },
  {
    md: path.join(__dirname, 'Tarea_5.2', 'reporte_tecnico.md'),
    html: path.join(__dirname, 'Tarea_5.2', 'reporte_tecnico.html'),
    pdf: path.join(__dirname, 'Tarea_5.2', 'reporte_tecnico.pdf'),
    title: 'Tarea 5.2: Reporte Técnico de Redes y Recursos Virtuales'
  },
  {
    md: path.join(__dirname, 'Tarea_5.3', 'memoria_tecnica.md'),
    html: path.join(__dirname, 'Tarea_5.3', 'memoria_tecnica.html'),
    pdf: path.join(__dirname, 'Tarea_5.3', 'memoria_tecnica.pdf'),
    title: 'Tarea 5.3: Memoria Técnica de Infraestructura Virtual Integrada'
  }
];

for (const t of tasks) {
  console.log(`[*] Procesando ${path.basename(t.md)}...`);
  const mdContent = fs.readFileSync(t.md, 'utf8');
  const htmlContent = markdownToHtml(mdContent, t.title);
  fs.writeFileSync(t.html, htmlContent, 'utf8');

  try {
    const cmd = `"${edgePath}" --headless --disable-gpu --run-all-compositor-stages-before-draw --no-pdf-header-footer --print-to-pdf="${t.pdf}" "${t.html}"`;
    execSync(cmd, { stdio: 'pipe' });
    console.log(`[+] PDF generado: ${t.pdf}`);
  } catch (err) {
    console.warn(`[!] Error al generar PDF con Edge: ${err.message}`);
  }
}

console.log('[*] Generación finalizada.');
