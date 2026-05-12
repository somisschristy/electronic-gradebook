import os
import csv
from datetime import datetime
import mysql.connector


DB_CONFIG = {
    "host": "localhost",
    "user": "root",
    "password": os.getenv("MYSQL_PASSWORD"), 
    "database": "gradebook",
}

STRUGGLING_THRESHOLD = 70.0  
def letter_grade(pct):
    if pct >= 90: return "A"
    if pct >= 80: return "B"
    if pct >= 70: return "C"
    if pct >= 60: return "D"
    return "F"


def main():
    if not DB_CONFIG["password"]:
        print("ERROR: MYSQL_PASSWORD is not set.")
        print('Windows: setx MYSQL_PASSWORD "yourpassword"  (then reopen terminal)')
        print('Mac/Linux: export MYSQL_PASSWORD="yourpassword"')
        return

    conn = mysql.connector.connect(**DB_CONFIG)
    cur = conn.cursor()

    cur.execute("SELECT student_id, first_name, last_name FROM Students ORDER BY last_name, first_name;")
    students = cur.fetchall()

    cur.execute("SELECT assignment_id, assignment_name, max_score, weight FROM Assignments ORDER BY assignment_id;")
    assignments = cur.fetchall()

    print("\nElectronic Gradebook")
    print("----------------------------------------")
    print("This gradebook shows automatic grade calculation, missing work tracking,")
    print("struggling-student identification, and progress report generation.")
    print(f"Updated: {datetime.now().strftime('%Y-%m-%d %H:%M')}\n")

    print("Assignments (weights):")
    for aid, name, max_score, weight in assignments:
        print(f"- {name:<12} max={float(max_score):>5.0f}  weight={float(weight):>5.0f}")
    print()

    results = []
    missing_list = []
    struggling_list = []

    # calculate weighted percent
    for student_id, first, last in students:
        student_name = f"{first} {last}"

        #no grade row or score is NULL, it counts as missing (0)
        cur.execute("""
            SELECT a.assignment_name, a.max_score, a.weight, g.score
            FROM Assignments a
            LEFT JOIN Grades g
              ON g.assignment_id = a.assignment_id
             AND g.student_id = %s
            ORDER BY a.assignment_id;
        """, (student_id,))
        rows = cur.fetchall()

        total_weight = 0.0
        weighted_sum = 0.0
        missing_assignments = []

        for assignment_name, max_score, weight, score in rows:
            w = float(weight)
            total_weight += w

            if score is None:
                missing_assignments.append(assignment_name)
                ratio = 0.0
            else:
                ratio = float(score) / float(max_score)

            weighted_sum += ratio * w

        pct = (weighted_sum / total_weight * 100.0) if total_weight else 0.0
        pct = round(pct, 2)
        lg = letter_grade(pct)

        results.append((student_name, pct, lg))

        if missing_assignments:
            missing_list.append((student_name, missing_assignments))

        if pct < STRUGGLING_THRESHOLD:
            struggling_list.append((student_name, pct))

    print("Current Grade Snapshot:")
    for student_name, pct, lg in sorted(results, key=lambda x: x[0]):
        print(f"- {student_name:<22} {pct:>6.2f}%  ({lg})")
    print()

    print("Missing Assignments (submission tracking):")
    if missing_list:
        for student_name, missing_assignments in sorted(missing_list, key=lambda x: x[0]):
            print(f"- {student_name}: {', '.join(missing_assignments)}")
    else:
        print("- None")
    print()

    print(f"Struggling Students (<{STRUGGLING_THRESHOLD:.0f}%):")
    if struggling_list:
        for student_name, pct in sorted(struggling_list, key=lambda x: x[1]):
            print(f"- {student_name} ({pct:.2f}%)")
    else:
        print("- None")
    print()

    os.makedirs("reports", exist_ok=True)
    report_path = os.path.join("reports", "progress_report.csv")

    with open(report_path, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["Teacher Progress Report (Ms. Carter)"])
        writer.writerow(["Generated At", datetime.now().isoformat(sep=" ", timespec="minutes")])
        writer.writerow([])
        writer.writerow(["Student", "Cumulative %", "Letter Grade", "Missing Assignments"])

        for student_name, pct, lg in sorted(results, key=lambda x: x[0]):
            missing_text = ""
            for n, miss in missing_list:
                if n == student_name:
                    missing_text = "; ".join(miss)
                    break
            writer.writerow([student_name, f"{pct:.2f}", lg, missing_text])

    print(f"Progress report exported: {report_path}\n")

    cur.close()
    conn.close()


if __name__ == "__main__":
    main()
