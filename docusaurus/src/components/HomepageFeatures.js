import clsx from 'clsx';
import Heading from '@theme/Heading';
import styles from './HomepageFeatures.module.css';

const FeatureList = [
  {
    title: 'Physical AI Principles',
    description: (
      <>
        Learn about embodied intelligence that operates in physical space,
        moving beyond digital AI models to create robots that interact in the real world.
      </>
    ),
  },
  {
    title: 'Comprehensive Curriculum',
    description: (
      <>
        4 progressive modules over 13 weeks, from ROS 2 fundamentals
        to Vision-Language-Action integration for conversational robotics.
      </>
    ),
  },
  {
    title: 'Hands-on Experience',
    description: (
      <>
        Practical exercises with NVIDIA Isaac, Gazebo simulation, Unity visualization,
        and real-world humanoid robot applications.
      </>
    ),
  },
];

function Feature({Svg, title, description}) {
  return (
    <div className={clsx('col col--4')}>
      <div className="text--center padding-horiz--md">
        <Heading as="h3">{title}</Heading>
        <p>{description}</p>
      </div>
    </div>
  );
}

export default function HomepageFeatures() {
  return (
    <section className={styles.features}>
      <div className="container">
        <div className="row">
          {FeatureList.map((props, idx) => (
            <Feature key={idx} {...props} />
          ))}
        </div>
      </div>
    </section>
  );
}