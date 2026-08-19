-- ofjira-scan — list tasks completed or dropped since a given time, in given projects.
-- Usage: osascript ofjira-scan.applescript <sinceEpochMs> <projectNamesJSON>
-- Prints a JSON array: [{"name":..., "status":"done"|"dropped", "project":...}, ...]

on run argv
	set sinceMs to item 1 of argv
	set projectsJSON to item 2 of argv
	set js to "
		(() => {
			const since = new Date(" & sinceMs & ");
			const wanted = " & projectsJSON & ";
			const out = [];
			flattenedTasks.forEach(t => {
				const p = t.containingProject;
				if (!p || !wanted.includes(p.name)) { return; }
				if (t.completed && t.completionDate && t.completionDate > since) {
					out.push({ name: t.name, status: 'done', project: p.name });
				} else if (t.taskStatus === Task.Status.Dropped && t.dropDate && t.dropDate > since) {
					out.push({ name: t.name, status: 'dropped', project: p.name });
				}
			});
			return JSON.stringify(out);
		})()
	"
	tell application "OmniFocus"
		return evaluate javascript js
	end tell
end run
