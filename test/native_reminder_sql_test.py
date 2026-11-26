import re,sqlite3,unittest,pathlib
class ReminderFilterTest(unittest.TestCase):
 def test_current_live_state(self):
  source=pathlib.Path(__file__).resolve().parents[1]/'android/app/src/main/kotlin/com/example/trajectory/ReminderPolicy.kt'
  sql=re.search(r'OUTSTANDING_SQL = "([^"]+)"',source.read_text()).group(1)
  db=sqlite3.connect(':memory:')
  db.executescript('CREATE TABLE goals(id,title,status,needs_review);CREATE TABLE daily_actions(goal_id,action_date,status,planned_value,completed_value,unit);')
  day='2026-11-23T00:00:00.000Z'
  db.executemany('INSERT INTO goals VALUES(?,?,?,?)',[('a','Read','active',0),('b','Paused','paused',0),('c','Review','active',1)])
  db.executemany('INSERT INTO daily_actions VALUES(?,?,?,?,?,?)',[(g,d,s,1,0,'page') for g,d,s in [('a',day,'planned'),('a',day,'skipped'),('a',day,'completed'),('a','yesterday','planned'),('b',day,'planned'),('c',day,'planned')]])
  result=db.execute(sql,(day,)).fetchall();self.assertEqual(len(result),1);self.assertEqual(result[0][2],1)
  db.execute("UPDATE daily_actions SET status='completed' WHERE goal_id='a' AND action_date=?",(day,));self.assertEqual(db.execute(sql,(day,)).fetchall(),[])
  db.execute("UPDATE daily_actions SET status='planned' WHERE goal_id='a' AND action_date=?",(day,));db.execute("DELETE FROM goals WHERE id='a'");self.assertEqual(db.execute(sql,(day,)).fetchall(),[])
if __name__=='__main__':unittest.main()
