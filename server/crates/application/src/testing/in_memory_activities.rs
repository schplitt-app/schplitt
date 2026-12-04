//! `ActivityRepository` in memory: tests add the activities and the names
//! a page lists.

use std::sync::Mutex;

use async_trait::async_trait;
use domain::{Activity, Category, GroupId};

use crate::ports::{ActivityPage, ActivityRepository, NamedMember, RepositoryError};

#[derive(Default)]
pub struct InMemoryActivities {
    activities: Mutex<Vec<(GroupId, Activity)>>,
    members: Mutex<Vec<NamedMember>>,
    categories: Mutex<Vec<Category>>,
}

impl InMemoryActivities {
    /// Adds an activity of `group`.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn add(&self, group: GroupId, activity: Activity) {
        self.activities.lock().unwrap().push((group, activity));
    }

    /// Names every page lists, whatever its activities name.
    ///
    /// # Panics
    ///
    /// If another thread panicked while holding the lock.
    pub fn name(&self, members: Vec<NamedMember>, categories: Vec<Category>) {
        *self.members.lock().unwrap() = members;
        *self.categories.lock().unwrap() = categories;
    }
}

#[async_trait]
impl ActivityRepository for InMemoryActivities {
    async fn list(
        &self,
        group: GroupId,
        before: Option<i64>,
        limit: usize,
    ) -> Result<ActivityPage, RepositoryError> {
        let mut items: Vec<Activity> = self
            .activities
            .lock()
            .unwrap()
            .iter()
            .filter(|(of, activity)| *of == group && before.is_none_or(|id| activity.id < id))
            .map(|(_, activity)| activity.clone())
            .collect();
        items.sort_by_key(|activity| std::cmp::Reverse(activity.id));
        let next = (items.len() > limit).then(|| items[limit - 1].id);
        items.truncate(limit);
        Ok(ActivityPage {
            items,
            next,
            members: self.members.lock().unwrap().clone(),
            categories: self.categories.lock().unwrap().clone(),
        })
    }
}
