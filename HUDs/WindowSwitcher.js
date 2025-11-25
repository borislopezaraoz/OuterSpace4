async function handleOuterSpaceMessage() {
  hud.show();
  const statusEl = document.getElementById('status');
  statusEl.textContent = 'Fetching windows…';

  const [windowsJSON, focusedId] = await Promise.all([
    cmd.json('aerospace list-windows --monitor focused --json --format %{workspace}%{app-name}%{window-id}%{window-title}'),
    cmd.run('aerospace list-windows --focused --format %{window-id}')
  ]);

  renderWindows(windowsJSON, focusedId);
}

function renderWindows(windows, focusedIdRaw) {
  const focusedId = parseInt(focusedIdRaw, 10);
  const byWorkspace = new Map();
  for (const win of windows) {
    if (!byWorkspace.has(win.workspace)) {
      byWorkspace.set(win.workspace, []);
    }
    byWorkspace.get(win.workspace).push(win);
  }

  const container = document.getElementById('workspaces');
  container.innerHTML = '';

  [...byWorkspace.entries()].sort().forEach(([workspace, wins]) => {
    const section = document.createElement('div');
    section.className = 'workspace';

    const title = document.createElement('div');
    title.className = 'workspace-title';
    title.textContent = `Workspace ${workspace}`;
    section.appendChild(title);

    const list = document.createElement('ul');
    list.className = 'window-list';

    wins.forEach((win) => {
      const item = document.createElement('li');
      item.textContent = `${win['app-name']} — ${win['window-title']}`;
      if (win['window-id'] === focusedId) {
        item.classList.add('selected');
      }
      list.appendChild(item);
    });

    section.appendChild(list);
    container.appendChild(section);
  });

  const statusEl = document.getElementById('status');
  statusEl.textContent = `Focused window: ${focusedId}`;
}
