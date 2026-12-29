// Read-only recovery inventory. Never print database record values or credentials.
import { readdirSync } from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
const root = 'C:/Users/bala/AppData/Local/Cursor/AgentStores';
function walk(dir) {
  for (const entry of readdirSync(dir, {withFileTypes:true})) {
    const file = path.join(dir,entry.name);
    if(entry.isDirectory()) walk(file);
    else if(entry.name === 'index.sqlite') {
      const db = new DatabaseSync(file,{readOnly:true});
      const tables = db.prepare("SELECT name FROM sqlite_master WHERE type='table'").all();
      for(const {name} of tables) {
        const table = '"'+name.replaceAll('"','""')+'"';
        const count = db.prepare(`SELECT count(*) AS count FROM ${table}`).get().count;
        const columns = db.prepare(`PRAGMA table_info(${table})`).all().map(c=>c.name);
        console.log(JSON.stringify({database:file,table:name,count,columns}));
      }
      db.close();
    }
  }
}
walk(root);
