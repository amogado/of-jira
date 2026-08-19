-- ofjira-scan — list tasks completed or dropped since a given time,
-- in given projects and/or in projects under given folders (subfolders included).
-- Usage: osascript ofjira-scan.applescript <sinceEpochMs> <projectNamesJSON> <folderNamesJSON>
-- Prints a JSON array: [{"name":..., "status":"done"|"dropped", "project":...}, ...]

on run argv
	set sinceMs to item 1 of argv
	set projectsJSON to item 2 of argv
	set foldersJSON to item 3 of argv
	set js to "
		(() => {
			const since = new Date(" & sinceMs & ");
			const wantedProjects = " & projectsJSON & ";
			const wantedFolders = " & foldersJSON & ";
			const inWatchedFolder = (p) => {
				for (let f = p.parentFolder; f; f = f.parent instanceof Folder ? f.parent : null) {
					if (wantedFolders.includes(f.name)) { return true; }
				}
				return false;
			};
			const out = [];
			flattenedTasks.forEach(t => {
				const p = t.containingProject;
				if (!p) { return; }
				if (!wantedProjects.includes(p.name) && !inWatchedFolder(p)) { return; }
				const ancestry = [];
				for (let f = p.parentFolder; f; f = f.parent instanceof Folder ? f.parent : null) {
					ancestry.push(f.name);
				}
				if (t.completed && t.completionDate && t.completionDate > since) {
					out.push({ name: t.name, status: 'done', project: p.name, folders: ancestry, note: t.note || '' });
				} else if (t.taskStatus === Task.Status.Dropped && t.dropDate && t.dropDate > since) {
					out.push({ name: t.name, status: 'dropped', project: p.name, folders: ancestry, note: t.note || '' });
				}
			});
			return JSON.stringify(out);
		})()
	"
	tell application "OmniFocus"
		return evaluate javascript js
	end tell
end run
